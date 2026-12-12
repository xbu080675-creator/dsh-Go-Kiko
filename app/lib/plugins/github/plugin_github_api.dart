// Read-only GitHub public issue access. No engine, credentials or user logs.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class PluginGitHubRepo {
  const PluginGitHubRepo(this.owner, this.name);
  final String owner;
  final String name;
  String get fullName => '$owner/$name';
  Uri get web => Uri.https('github.com', '/$fullName/issues');
  Uri api(String suffix, [Map<String, String>? query]) =>
      Uri.https('api.github.com', '/repos/$fullName/$suffix', query);

  static PluginGitHubRepo? parse(String? raw) {
    if (raw == null) return null;
    final uri = Uri.tryParse(raw.trim().replaceFirst(RegExp(r'^git\+'), ''));
    if (uri == null || uri.scheme != 'https' || uri.host != 'github.com' ||
        uri.userInfo.isNotEmpty || uri.hasPort) {
      return null;
    }
    final parts = uri.pathSegments.where((p) => p.isNotEmpty).toList();
    if (parts.length < 2) return null;
    final owner = parts[0], name = parts[1].replaceFirst(RegExp(r'\.git$'), '');
    final valid = RegExp(r'^[A-Za-z0-9_.-]{1,100}$');
    if (!valid.hasMatch(owner) || !valid.hasMatch(name) ||
        owner == '.' || owner == '..' || name == '.' || name == '..') {
      return null;
    }
    if (const ['settings', 'topics', 'search', 'marketplace', 'orgs', 'users'].contains(owner.toLowerCase())) return null;
    return PluginGitHubRepo(owner, name);
  }

  static PluginGitHubRepo? first(Iterable<String?> candidates) {
    for (final value in candidates) {
      final repo = parse(value);
      if (repo != null) return repo;
    }
    return null;
  }
}

class PluginGitHubPost {
  const PluginGitHubPost({required this.author, required this.association, required this.body, required this.updated});
  final String author, association, body, updated;
  bool get maintainer => const ['OWNER', 'MEMBER', 'COLLABORATOR'].contains(association);
  factory PluginGitHubPost.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    return PluginGitHubPost(
      author: user is Map ? (user['login']?.toString() ?? '') : '',
      association: json['author_association']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      updated: json['updated_at']?.toString() ?? '',
    );
  }
}

class PluginGitHubIssue {
  const PluginGitHubIssue({required this.number, required this.title, required this.state,
    required this.comments, required this.post});
  final int number, comments;
  final String title, state;
  final PluginGitHubPost post;
  factory PluginGitHubIssue.fromJson(Map<String, dynamic> json) => PluginGitHubIssue(
    number: json['number'] as int,
    title: json['title'] as String? ?? '',
    state: json['state'] as String? ?? '',
    comments: json['comments'] as int? ?? 0,
    post: PluginGitHubPost.fromJson(json),
  );
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty || '#$number'.contains(q) || title.toLowerCase().contains(q) ||
        post.body.toLowerCase().contains(q);
  }
}

class PluginGitHubException implements Exception {
  const PluginGitHubException(this.kind, [this.status]);
  final String kind;
  final int? status;
}

class PluginGitHubApi {
  PluginGitHubApi(this.repo, {http.Client? client, this.mirrorResolver}) : _client = client ?? http.Client();
  final Future<Uri?> Function()? mirrorResolver;
  final PluginGitHubRepo repo;
  final http.Client _client;
  static const _limit = 4 * 1024 * 1024;
  static const _timeout = Duration(seconds: 15);
  void close() => _client.close();

  Future<Object?> _getJson(Uri uri) async {
    try {
      return await _request(uri);
    } on PluginGitHubException catch (error) {
      if (error.status == null || error.status! < 500 || error.status! > 599) rethrow;
    } on TimeoutException {
      // Only transport errors or upstream 5xx qualify for the explicit fallback.
    } on SocketException {
      // See above.
    } on http.ClientException {
      // See above.
    }
    final mirror = await mirrorResolver?.call();
    if (mirror == null) throw const PluginGitHubException('network');
    return _request(mirrorUri(mirror, uri));
  }

  static Uri mirrorUri(Uri base, Uri original) {
    if (base.scheme != 'https' || base.host.isEmpty || base.userInfo.isNotEmpty ||
        base.hasQuery || base.hasFragment || original.scheme != 'https' || original.host != 'api.github.com' ||
        !original.path.startsWith('/repos/')) {
      throw const PluginGitHubException('mirror');
    }
    return base.replace(pathSegments: [...base.pathSegments.where((p) => p.isNotEmpty), ...original.pathSegments],
      query: original.hasQuery ? original.query : null);
  }

  Future<Object?> _request(Uri uri) async {
    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers.addAll({'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28', 'User-Agent': 'DSH-derivative-plugin-issues'});
    final response = await _client.send(request).timeout(_timeout);
    if (response.statusCode != 200) {
      final sub = response.stream.listen((_) {});
      await sub.cancel();
      final status = response.statusCode;
      throw PluginGitHubException(
        status == 429 || (status == 403 && response.headers['x-ratelimit-remaining'] == '0') ? 'rate' :
        status == 404 || status == 410 ? 'unavailable' : 'http', status);
    }
    final bytes = <int>[];
    await for (final chunk in response.stream.timeout(_timeout)) {
      if (bytes.length + chunk.length > _limit) throw const PluginGitHubException('size');
      bytes.addAll(chunk);
    }
    return jsonDecode(utf8.decode(bytes));
  }

  Future<List<Map<String, dynamic>>> _get(Uri uri) async {
    final data = await _getJson(uri);
    if (data is! List) throw const PluginGitHubException('format');
    return data.whereType<Map<String, dynamic>>().toList();
  }

  Future<List<PluginGitHubIssue>> issues({int page = 1, String state = 'all'}) async {
    if (page < 1 || !const ['all', 'open', 'closed'].contains(state)) throw ArgumentError('page/state');
    final rows = await _get(repo.api('issues', {'state':state, 'sort':'updated',
      'direction':'desc', 'per_page':'30', 'page':'$page'}));
    // GitHub's issues endpoint includes PRs; don't present those as issues.
    return rows.where((r) => !r.containsKey('pull_request')).map(PluginGitHubIssue.fromJson).toList();
  }

  /// Resolve the default branch once, then browse an immutable repository snapshot.
  Future<String> sourceRevision() async {
    final rows = await _get(repo.api('commits', {'per_page': '1'}));
    final sha = rows.firstOrNull?['sha'];
    if (sha is! String || !_validRevision(sha)) throw const PluginGitHubException('format');
    return sha;
  }

  static bool _validRevision(String sha) => RegExp(r'^[0-9a-f]{40}
    if (number <= 0 || page <= 0) throw ArgumentError('issue/page');
    final rows = await _get(repo.api('issues/$number/comments', {'per_page':'30','page':'$page'}));
    return rows.map(PluginGitHubPost.fromJson).toList();
  }
}
).hasMatch(sha);
  Uri _contents(String revision, String path) {
    if (!_validRevision(revision)) throw ArgumentError('revision');
    final parts = path.isEmpty ? <String>[] : path.split('/');
    if (parts.any((p) => p.isEmpty || p == '.' || p == '..' || p.contains('\\\\'))) {
      throw ArgumentError('path');
    }
    return Uri.https('api.github.com', '/repos/${repo.fullName}/contents', {'ref': revision})
      .replace(pathSegments: ['repos', repo.owner, repo.name, 'contents', ...parts]);
  }

  Future<List<PluginGitHubSourceEntry>> sourceDirectory(String revision, String path) async {
    final rows = await _get(_contents(revision, path));
    final result = rows.map(PluginGitHubSourceEntry.fromJson).where((entry) {
      final prefix = path.isEmpty ? '' : '$path/';
      return entry.path == '$prefix${entry.name}' && entry.name.isNotEmpty &&
          !entry.name.contains('/') && entry.name != '.' && entry.name != '..';
    }).toList();
    result.sort((a, b) {
      if (a.directory != b.directory) return a.directory ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return result;
  }

  Future<String> sourceText(String revision, PluginGitHubSourceEntry entry) async {
    if (entry.type != 'file' || entry.size < 0 || entry.size > 256 * 1024) {
      throw const PluginGitHubException('size');
    }
    final data = await _getJson(_contents(revision, entry.path));
    if (data is! Map || data['type'] != 'file' || data['encoding'] != 'base64' ||
        data['sha'] != entry.sha || data['content'] is! String) {
      throw const PluginGitHubException('format');
    }
    final bytes = base64Decode((data['content'] as String).replaceAll(RegExp(r'\s'), ''));
    if (bytes.length > 256 * 1024 || bytes.length != entry.size || bytes.contains(0)) {
      throw const PluginGitHubException('size');
    }
    return utf8.decode(bytes);
  }

  Future<List<PluginGitHubPost>> comments(int number, {int page = 1}) async {
    if (number <= 0 || page <= 0) throw ArgumentError('issue/page');
    final rows = await _get(repo.api('issues/$number/comments', {'per_page':'30','page':'$page'}));
    return rows.map(PluginGitHubPost.fromJson).toList();
  }
}

class PluginGitHubSourceEntry {
  const PluginGitHubSourceEntry({required this.name, required this.path, required this.type,
    required this.sha, required this.size});
  final String name, path, type, sha;
  final int size;
  bool get directory => type == 'dir';
  factory PluginGitHubSourceEntry.fromJson(Map<String, dynamic> json) => PluginGitHubSourceEntry(
    name: json['name'] as String? ?? '', path: json['path'] as String? ?? '',
    type: json['type'] as String? ?? '', sha: json['sha'] as String? ?? '', size: json['size'] as int? ?? -1,
  );
}
