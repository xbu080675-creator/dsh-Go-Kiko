import 'package:shared_preferences/shared_preferences.dart';

/// Public, unauthenticated GitHub API only. No built-in third-party service.
class PluginGitHubNetwork {
  static const _key = 'kiko.github.publicApiMirror.v1';

  static Uri? parse(String raw) {
    if (raw.trim().isEmpty) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty ||
        uri.hasQuery || uri.hasFragment || uri.pathSegments.any((p) => p == '.' || p == '..')) {
      throw const FormatException('Expected HTTPS API base URL without credentials, query or fragment');
    }
    return uri;
  }

  static Future<Uri?> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      return parse(prefs.getString(_key) ?? '');
    } on FormatException {
      return null;
    }
  }

  static Future<void> save(String raw) async {
    final uri = parse(raw);
    final prefs = await SharedPreferences.getInstance();
    final saved = uri == null ? await prefs.remove(_key) : await prefs.setString(_key, uri.toString());
    if (!saved) throw StateError('Could not save GitHub access setting');
  }
}
