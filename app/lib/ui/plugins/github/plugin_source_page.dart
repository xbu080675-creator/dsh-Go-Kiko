import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../plugins/github/plugin_github_api.dart';
import '../../../plugins/github/plugin_github_network.dart';
import '../../common/list_page_row.dart';
import '../../shell/page_frame.dart';
import 'github_network_settings.dart';

String _tr(BuildContext context, String zh, String en) =>
    Localizations.localeOf(context).languageCode == 'zh' ? zh : en;

void openPluginSource(BuildContext context, PluginGitHubRepo repo, {String? version}) {
  unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => PluginSourcePage(repo: repo, version: version),
  )));
}

class PluginSourcePage extends StatefulWidget {
  const PluginSourcePage({super.key, required this.repo, this.version, this.revision, this.path = '', this.depth = 0});
  final PluginGitHubRepo repo;
  final String? version, revision;
  final String path;
  final int depth;

  @override
  State<PluginSourcePage> createState() => _PluginSourcePageState();
}

class _PluginSourcePageState extends State<PluginSourcePage> {
  late final _api = PluginGitHubApi(widget.repo, mirrorResolver: PluginGitHubNetwork.load);
  late Future<(String, List<PluginGitHubSourceEntry>)> _data = _load();
  String _query = '';
  Future<(String, List<PluginGitHubSourceEntry>)> _load() async {
    final revision = widget.revision ?? await _api.sourceRevision();
    return (revision, await _api.sourceDirectory(revision, widget.path));
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: _tr(context, '仓库源码', 'Repository source'),
    subtitle: Text(widget.repo.fullName + (widget.path.isEmpty ? '' : '/${widget.path}')),
    slivers: [SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverList.list(children: [
      Text(_tr(context, '这是 GitHub 仓库默认分支的固定提交，只读。并非已安装 npm 包的源码。',
        'Read-only snapshot of the default branch on GitHub, not the installed npm package.')),
      if (widget.version != null) Text(_tr(context, '插件版本：${widget.version}（尚未关联源码版本）',
        'Plugin version: ${widget.version} (not mapped to source)')),
      TextButton(onPressed: () => unawaited(showGitHubNetworkSettings(context)),
        child: Text(_tr(context, '访问线路设置', 'Access settings'))),
      TextField(onChanged: (v) => setState(() => _query = v.toLowerCase().trim()),
        decoration: InputDecoration(prefixIcon: const Icon(Icons.search),
          hintText: _tr(context, '搜索当前目录', 'Search this directory'))),
      const SizedBox(height: 12),
      FutureBuilder<(String, List<PluginGitHubSourceEntry>)>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError || !snapshot.hasData) {
            return Column(children: [
              Text(_tr(context, '源码读取失败：网络、限流或仓库不可用。', 'Source unavailable: network, rate limit or repository.')),
              TextButton(onPressed: () => setState(() => _data = _load()), child: Text(_tr(context, '重试', 'Retry'))),
            ]);
          }
          final (revision, entries) = snapshot.data!;
          final visible = entries.where((e) => e.name.toLowerCase().contains(_query)).toList();
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SelectableText('Commit: $revision', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            if (entries.length >= 1000) Text(_tr(context, 'GitHub 目录最多返回 1000 项，可能未列全。', 'GitHub directory limit: 1000 entries; listing may be incomplete.')),
            if (visible.isEmpty) Text(_tr(context, '没有匹配文件', 'No matching files')),
            if (visible.isNotEmpty) ListPageCard(margin: EdgeInsets.zero, children: [
              for (final entry in visible)
                ListPageRow(icon: entry.directory ? Icons.folder_outlined : Icons.description_outlined,
                  title: entry.name, titleMaxLines: 2, meta: entry.directory ? null : '${entry.size} B',
                  onTap: entry.directory && widget.depth < 20 ? () => unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => PluginSourcePage(repo: widget.repo, version: widget.version, revision: revision,
                      path: entry.path, depth: widget.depth + 1))))
                    : entry.type == 'file' && entry.size >= 0 && entry.size <= 256 * 1024 ?
                      () => unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => _SourceTextPage(repo: widget.repo, revision: revision, entry: entry)))) : null),
            ]),
          ]);
        },
      ),
    ]))],
  );
}

class _SourceTextPage extends StatefulWidget {
  const _SourceTextPage({required this.repo, required this.revision, required this.entry});
  final PluginGitHubRepo repo;
  final String revision;
  final PluginGitHubSourceEntry entry;
  @override
  State<_SourceTextPage> createState() => _SourceTextPageState();
}

class _SourceTextPageState extends State<_SourceTextPage> {
  late final _api = PluginGitHubApi(widget.repo, mirrorResolver: PluginGitHubNetwork.load);
  late Future<String> _data = _api.sourceText(widget.revision, widget.entry);
  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: widget.entry.name,
    subtitle: Text('${widget.repo.fullName} · ${widget.revision.substring(0, 8)}'),
    slivers: [SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverList.list(children: [
      SelectableText(widget.entry.path),
      FutureBuilder<String>(future: _data, builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError || !snapshot.hasData) {
          return Column(children: [
            Text(_tr(context, '无法读取 UTF-8 文本（文件过大、二进制或网络错误）。', 'Cannot read UTF-8 text (size, binary or network error).')),
            TextButton(onPressed: () => setState(() => _data = _api.sourceText(widget.revision, widget.entry)),
              child: Text(_tr(context, '重试', 'Retry'))),
          ]);
        }
        final text = snapshot.data!;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextButton.icon(icon: const Icon(Icons.copy), onPressed: () => unawaited(Clipboard.setData(ClipboardData(text: text))),
            label: Text(_tr(context, '复制源码', 'Copy source'))),
          // Plain text only. No execution, WebView, image fetching or Agent instructions.
          SelectableText(text, style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 12)),
        ]);
      }),
    ]))],
  );
}
