import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/app_language.dart';
import 'package:voting_pro/main.dart';

void main() {
  setUp(() {
    AppLanguage.current = 'en';
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => AppLanguage.current = 'en');

  testWidgets('A Style, B Style and Tagra galleries keep selection exclusive',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(Editor));

    state.addLetterStyleOverlay('assets/a_letter_styles/A_Style_01.png', true);
    state.addLetterStyleOverlay('assets/b_letter_styles/B_Style_01.png', false);
    await tester.pump();
    expect(state.letterOverlays.length, 2);
    expect(state.selectedLetterOverlayIndex, 1);
    expect(state.selectedTagraStickerIndex, isNull);

    // The first-launch logo is already on the canvas. Open its gallery so
    // choosing another Tagra design replaces that logo instead of adding a layer.
    state.openTagraStickerGallery();
    await tester.pump();
    expect(state.selectedTagraStickerIndex, 0);
    state.addTagraStickerOverlay(
      'assets/tagra_muqabla_stickers/Tagra_Muqabla_01_Royal_Gold.png',
    );
    await tester.pump();
    expect(state.selectedTagraStickerIndex, 0);
    expect(state.selectedLetterOverlayIndex, isNull);

    state.openLetterStyleGallery(false);
    await tester.pump();
    expect(state.selectedTagraStickerIndex, isNull);
    expect(state.selectedLetterOverlayIndex, 1);
    expect(state.letterOverlays[1].sideA, isFalse);

    state.openTagraStickerGallery();
    await tester.pump();
    expect(state.selectedTagraStickerIndex, 0);
    expect(state.selectedLetterOverlayIndex, isNull);

    state.openLetterStyleGallery(true);
    await tester.pump();
    expect(state.selectedTagraStickerIndex, isNull);
    expect(state.selectedLetterOverlayIndex, 0);
    expect(state.letterOverlays[0].sideA, isTrue);
    expect(tester.takeException(), isNull);
  });
}
