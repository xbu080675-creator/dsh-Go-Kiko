import 'package:flutter/material.dart';

import '../../../plugins/github/plugin_github_network.dart';

Future<void> showGitHubNetworkSettings(BuildContext context) async {
  final zh = Localizations.localeOf(context).languageCode == 'zh';
  String tr(String a, String b) => zh ? a : b;
  final initial = await PluginGitHubNetwork.load();
  if (!context.mounted) return;
  var value = initial?.toString() ?? '';
  final selected = await showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(tr('GitHub 访问线路', 'GitHub access')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(tr('默认官方直连。仅在连接错误或 5xx 时使用你指定的 HTTPS 公开 API 反代。反代可看到仓库和请求路径，不会发送账号、密钥或本机日志。留空关闭。',
          'Direct by default. On connection errors or 5xx only, use your explicit HTTPS public API mirror. The mirror sees repository and request paths; no accounts, tokens or local logs are sent. Leave empty to disable.')),
        const SizedBox(height: 12),
        TextFormField(initialValue: value, onChanged: (v) => value = v, autocorrect: false,
          keyboardType: TextInputType.url, decoration: const InputDecoration(hintText: 'https://example.org/github-api')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog), child: Text(tr('取消', 'Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(dialog, value), child: Text(tr('保存', 'Save'))),
      ],
    ),
  );
  if (selected == null || !context.mounted) return;
  try {
    await PluginGitHubNetwork.save(selected);
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(tr('线路已保存，下次请求生效', 'Saved. Applies to the next request.'))),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(tr('保存失败：请检查 HTTPS 地址及存储', 'Could not save: check HTTPS URL and storage'))),
      );
    }
  }
}
