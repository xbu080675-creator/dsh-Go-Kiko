import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/chat/widgets/kiko_edit_prompt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../chat/support/harness.dart';

void main() {
  testWidgets('edit is cancelled or returns the new text only on confirm', (tester) async {
    String? result;
    var completed = false;
    usePhoneView(tester);
    await tester.pumpWidget(testApp(Scaffold(body: Builder(builder: (context) {
      return TextButton(onPressed: () async {
        result = await showKikoEditPrompt(context, text: 'Original');
        completed = true;
      }, child: const Text('Open editor'));
    }))));
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byKey(const ValueKey('kiko-edit-field'))).controller!.text, 'Original');
    await tester.enterText(find.byKey(const ValueKey('kiko-edit-field')), 'Changed');
    await tester.tap(find.text(appL10n.commonCancel));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(result, isNull);
    completed = false;
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('kiko-edit-field')), 'Changed');
    await tester.tap(find.byKey(const ValueKey('kiko-edit-confirm')));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(result, 'Changed');
  });
}
