import 'package:dsh_app/pets/pet_prefs.dart' as prefs;
import 'package:dsh_app/pets/pet_state.dart';
import 'package:dsh_app/state/app_info.dart';
import 'package:dsh_app/ui/launch/kiko_launch_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Kiko keeps existing community selections and defaults to whale girl', () {
    expect(prefs.builtInPets, ['whale-girl', 'deepy-whale', 'pink-fish', 'community-whale-girl']);
    expect(prefs.defaultPetId, 'whale-girl');
  }, skip: !AppInfo.isKiko);

  test('preset heights and custom bounds follow the build channel', () {
    expect(PetSize.small.bodyHeight, AppInfo.isKiko ? 30 : 22);
    expect(PetSize.medium.bodyHeight, AppInfo.isKiko ? 54 : 30);
    expect(PetSize.large.bodyHeight, AppInfo.isKiko ? 69 : 40);
    expect(PetSize.customMin, 15);
    expect(PetSize.customMax, 90);
  });

  testWidgets('Kiko motion settles on independent wordmark', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: KikoLaunchArt(
      progress: const AlwaysStoppedAnimation(1.0),
      cover: const Rect.fromLTWH(120, 180, 160, 160),
      dark: false,
    ))));
    expect(find.byKey(KikoLaunchArt.markKey), findsOneWidget);
    expect(find.text('Kiko'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, skip: !AppInfo.isKiko);
}
