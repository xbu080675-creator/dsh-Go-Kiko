import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import '../../common/app_sheet.dart';

/// Editing stays on the original conversation until the user confirms.
Future<String?> showKikoEditPrompt(BuildContext context, {
  required String text,
  bool reattach = false,
  bool composeOnly = false,
  bool allowEmpty = false,
}) =>
    showAppSheet<String>(
      context,
      isScrollControlled: true,
      dismissal: SheetDismissal.button,
      builder: (_) => _KikoEditPrompt(text: text, reattach: reattach, composeOnly: composeOnly, allowEmpty: allowEmpty),
    );

class _KikoEditPrompt extends StatefulWidget {
  const _KikoEditPrompt({required this.text, required this.reattach, required this.composeOnly, required this.allowEmpty});
  final String text;
  final bool reattach;
  final bool composeOnly;
  final bool allowEmpty;

  @override
  State<_KikoEditPrompt> createState() => _KikoEditPromptState();
}

class _KikoEditPromptState extends State<_KikoEditPrompt> {
  late final TextEditingController _text = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.chatEditAndResend, style: theme.textTheme.titleLarge),
              if (widget.reattach) ...[
                const SizedBox(height: 8),
                Text(l10n.chatOpenedInNewChatReattach, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('kiko-edit-field'),
                controller: _text,
                autofocus: true,
                minLines: 3,
                maxLines: 8,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainer,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const ValueKey('kiko-edit-confirm'),
                    onPressed: _text.text.trim().isEmpty && !widget.allowEmpty
                        ? null
                        : () => Navigator.pop(context, _text.text),
                    child: Text(widget.composeOnly ? l10n.chatEditAndResend : l10n.commonSend),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
