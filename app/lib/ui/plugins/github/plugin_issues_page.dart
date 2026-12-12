import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shell/page_frame.dart';
import '../../common/list_page_row.dart';
import '../../../plugins/github/plugin_github_api.dart';
import '../../../plugins/github/plugin_github_network.dart';
import 'github_network_settings.dart';

String _tr(BuildContext context, String zh, String en) =>
    Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

void openPluginIssues(BuildContext context, PluginGitHubRepo repo, {String? version}) {
  unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => PluginIssuesPage(repo: repo, version: version),
  )));
}

String _error(BuildContext context, Object error) {
  if (error is PluginGitHubException) {
    if (error.kind == 'rate') return _tr(context, 'GitHub 请求额度已用完，请稍后再试。', 'GitHub rate limit reached. Try again later.');
    if (error.kind == 'unavailable') return _tr(context, '仓库不可访问或未开放 Issues。', 'Repository or issues unavailable.');
    return _tr(context, 'GitHub 请求失败', 'GitHub request failed') + (error.status == null ? '' : ' (${error.status})');
  }
  return _tr(context, '连接 GitHub 失败，请检查网络。', 'Could not reach GitHub. Check your network.');
}

Future<void> _external(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {
    // Keep the native page usable if no browser can open the link.
  }
  if (context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(_tr(context, '无法打开浏览器', 'Could not open browser'))),
    );
  }
}

class PluginIssuesPage extends StatefulWidget {
  const PluginIssuesPage({super.key, required this.repo, this.version});
  final PluginGitHubRepo repo;
  final String? version;
  @override
  State<PluginIssuesPage> createState() => _PluginIssuesPageState();
}

class _PluginIssuesPageState extends State<PluginIssuesPage> {
  late final _api = PluginGitHubApi(widget.repo, mirrorResolver: PluginGitHubNetwork.load);
  List<PluginGitHubIssue> _items = [];
  Object? _failure;
  bool _loading = false, _more = true;
  int _page = 0;
  String _state = 'all', _query = '';
  @override
  void initState() {
    super.initState();
    unawaited(_load(reset: true));
  }
  @override
  void dispose() {
    _api.close();
    super.dispose();
  }
  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failure = null;
      if (reset) { _items = []; _page = 0; _more = true; }
    });
    try {
      final next = await _api.issues(page: _page + 1, state: _state);
      if (!mounted) return;
      setState(() {
        final seen = _items.map((e) => e.number).toSet();
        _items = [..._items, ...next.where((e) => seen.add(e.number))];
        _page++;
        // PRs are filtered, so even a short page may have more issues.
        // Stop on an empty page; cap a single browsing session.
        _more = next.isNotEmpty && _page < 20;
      });
    } catch (e) {
      if (mounted) setState(() => _failure = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _items.where((i) => i.matches(_query)).toList();
    return AppPage(
      title: _tr(context, 'GitHub 问题反馈', 'GitHub Issues'),
      subtitle: Text(widget.repo.fullName + (widget.version == null ? '' : ' · v${widget.version}')),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          sliver: SliverList.list(children: [
            Text(_tr(context, '公开仓库，只读。不上传聊天、日志或密钥；版本相关性需自行核对。', 'Public repository, read-only. No chats, logs or keys uploaded; verify version applicability.')),
            TextButton(onPressed: () => unawaited(showGitHubNetworkSettings(context)),
              child: Text(_tr(context, '访问线路设置', 'Access settings'))),
            const SizedBox(height: 12),
            TextField(onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search),
                hintText: _tr(context, '搜索已加载的问题', 'Search loaded issues'))),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final entry in [('all', '全部', 'All'), ('open', '未关闭', 'Open'), ('closed', '已关闭', 'Closed')])
                ChoiceChip(label: Text(_tr(context, entry.$2, entry.$3)),
                  selected: _state == entry.$1,
                  onSelected: _loading ? null : (_) { setState(() => _state = entry.$1); unawaited(_load(reset: true)); }),
            ]),
            Row(children: [
              TextButton.icon(onPressed: _loading ? null : () => unawaited(_load(reset: true)),
                icon: const Icon(Icons.refresh), label: Text(_tr(context, '刷新', 'Refresh'))),
              const Spacer(),
              TextButton(onPressed: () => unawaited(_external(context, widget.repo.web)),
                child: Text(_tr(context, '打开 GitHub', 'Open GitHub'))),
            ]),
            if (_failure != null) Text(_error(context, _failure!)),
            if (!_loading && _failure == null && visible.isEmpty)
              Text(_tr(context, '当前已加载的问题中没有匹配项。', 'No matches in loaded issues.')),
            if (visible.isNotEmpty) ListPageCard(margin: EdgeInsets.zero, children: [
              for (final issue in visible)
                ListPageRow(title: '#${issue.number} ${issue.title}', titleMaxLines: 3,
                  subtitle: '${issue.state == 'closed' ? _tr(context, '已关闭', 'Closed') : _tr(context, '未关闭', 'Open')} · ${issue.post.author}',
                  meta: '${issue.comments}', chevron: true,
                  onTap: () => unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => _IssueThread(repo: widget.repo, issue: issue))))),
            ]),
            if (_loading) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
            if (_more && !_loading) TextButton(onPressed: () => unawaited(_load()),
              child: Text(_tr(context, '加载更多', 'Load more'))),
          ]),
        ),
      ],
    );
  }
}

class _IssueThread extends StatefulWidget {
  const _IssueThread({required this.repo, required this.issue});
  final PluginGitHubRepo repo;
  final PluginGitHubIssue issue;
  @override
  State<_IssueThread> createState() => _IssueThreadState();
}

class _IssueThreadState extends State<_IssueThread> {
  late final _api = PluginGitHubApi(widget.repo, mirrorResolver: PluginGitHubNetwork.load);
  List<PluginGitHubPost> _posts = [];
  Object? _failure;
  bool _loading = false, _more = true;
  int _page = 0;
  @override
  void initState() { super.initState(); unawaited(_load()); }
  @override
  void dispose() { _api.close(); super.dispose(); }

  Future<void> _load() async {
    if (_loading) return;
    setState(() { _loading = true; _failure = null; });
    try {
      final next = await _api.comments(widget.issue.number, page: _page + 1);
      if (!mounted) return;
      setState(() { _posts = [..._posts, ...next]; _page++; _more = next.length == 30 && _page < 20; });
    } catch (e) {
      if (mounted) setState(() => _failure = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _post(BuildContext context, PluginGitHubPost post) => Card(
    child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(post.author + (post.maintainer ? ' · ${_tr(context, '仓库成员/协作者', 'Repository member/collaborator')}' : ''),
          style: Theme.of(context).textTheme.titleSmall),
        Text(post.updated, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        // Untrusted GitHub text is displayed literally, never executed or passed to Agent.
        SelectableText(post.body),
      ],
    )),
  );

  @override
  Widget build(BuildContext context) => AppPage(
    title: '#${widget.issue.number} ${widget.issue.title}',
    subtitle: Text(widget.repo.fullName),
    slivers: [SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverList.list(children: [
      TextButton(onPressed: () => unawaited(_external(context,
        Uri.https('github.com', '/${widget.repo.fullName}/issues/${widget.issue.number}'))),
        child: Text(_tr(context, '查看原始 Issue', 'View original issue'))),
      _post(context, widget.issue.post),
      for (final post in _posts) _post(context, post),
      if (_failure != null) Text(_error(context, _failure!)),
      if (_loading) const Center(child: CircularProgressIndicator()),
      if (_more && !_loading) TextButton(onPressed: () => unawaited(_load()),
        child: Text(_tr(context, '加载回复', 'Load replies'))),
    ]))],
  );
}
