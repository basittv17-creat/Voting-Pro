// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart' show Editor;
import 'package:voting_pro/widgets/letter_artwork.dart';

void main() {
  testWidgets('Non-default A and B survive autosave, reopen and export',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<dynamic> open() async {
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      final dynamic state = tester.state(find.byType(Editor));
      await tester.runAsync(() async {
        await state.projectRestoreFuture;
      });
      await tester.pumpAndSettle();
      return state;
    }

    dynamic state = await open();
    const a = 'assets/a_letter_styles/A_Style_09.png';
    const b = 'assets/b_letter_styles/B_Style_07.png';
    state.addLetterStyleOverlay(a, true);
    state.letterOverlays[0].scale = 1.25;
    state.letterOverlays[0].position = const Offset(51, 52);
    state.addLetterStyleOverlay(b, false);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() async {
      await state.projectSaveFuture;
    });
    await tester.pumpWidget(const SizedBox());
    state = await open();
    expect(state.letterOverlays[0].asset, a);
    expect(state.letterOverlays[0].scale, 1.25);
    expect(state.letterOverlays[0].position, const Offset(51, 52));
    expect(state.letterOverlays[1].asset, b);
    expect(find.byType(LetterArtwork), findsWidgets);
    state.addLetterStyleOverlay(b, false);
    await tester.pump();
    final bytes = await tester.runAsync(() async {
      final capture =
          state.capturePosterWithoutControls() as Future<List<int>?>;
      await tester.pump();
      return capture.timeout(const Duration(seconds: 20));
    });
    expect(bytes?.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
    await tester.pumpAndSettle();
    expect(state.selectedLetterOverlayIndex, 1);
    expect(tester.takeException(), isNull);
  });
}
