import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/app_language.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/premium_vs.dart';
import 'package:voting_pro/widgets/side_label_artwork.dart';

const _projectKey = 'voting_pro_project_v1';

Future<dynamic> _openFreshEditor(WidgetTester tester) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    final editor = tester.state(find.byType(Editor)) as dynamic;
    await (editor.projectRestoreFuture as Future<void>).timeout(
      const Duration(seconds: 5),
    );
    await (editor.projectSaveFuture as Future<void>).timeout(
      const Duration(seconds: 5),
    );
  });
  await tester.pumpAndSettle();
  return tester.state(find.byType(Editor)) as dynamic;
}

void main() {
  setUp(() {
    AppLanguage.current = 'en';
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => AppLanguage.current = 'en');

  testWidgets('first launch opens and saves the editable A-vs-B default design',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final editor = await _openFreshEditor(tester);

    expect(editor.selectedReadyMadeTemplate, isNull);
    expect(
      editor.selectedStylishFrame,
      'assets/stylish_frames/12_golden_border_frame.png',
    );
    expect(
      editor.selectedASideLabel,
      'assets/label_bars/a_side/A_Side_Style_1.png',
    );
    expect(
      editor.selectedBSideLabel,
      'assets/label_bars/b_side/B_Side_Style_2.png',
    );
    expect(editor.vsStyle, 'Royal Gold');
    expect(editor.showVs, isTrue);

    expect(editor.letterOverlays, hasLength(2));
    expect(
      editor.letterOverlays[0].asset,
      'assets/a_letter_styles/A_Style_01.png',
    );
    expect(editor.letterOverlays[0].sideA, isTrue);
    expect(
      editor.letterOverlays[1].asset,
      'assets/b_letter_styles/B_Style_01.png',
    );
    expect(editor.letterOverlays[1].sideA, isFalse);

    expect(editor.tagraStickerOverlays, hasLength(1));
    expect(
      editor.tagraStickerOverlays[0].asset,
      'assets/tagra_muqabla_stickers/Tagra_Muqabla_01_Royal_Gold.png',
    );
    expect(editor.tagraStickerOverlays[0].position.dx, greaterThan(140));
    expect(editor.leftVotingSticker, 'vector:bear');
    expect(editor.rightVotingSticker, 'vector:elephant');

    expect(find.byKey(const ValueKey('poster-vs')), findsOneWidget);
    expect(find.byType(PremiumVsRenderer), findsOneWidget);
    expect(find.byType(SideLabelArtwork), findsNWidgets(2));
    expect(find.byKey(const ValueKey('voting-sticker-A')), findsOneWidget);
    expect(find.byKey(const ValueKey('voting-sticker-B')), findsOneWidget);

    // Both badges must sit flush against the poster's top corners. The
    // Screenshot widget captures this same Stack, so export uses these offsets.
    final stickerAPlacement = tester.widget<Positioned>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('voting-sticker-A')),
            matching: find.byType(Positioned),
          )
          .first,
    );
    final stickerBPlacement = tester.widget<Positioned>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('voting-sticker-B')),
            matching: find.byType(Positioned),
          )
          .first,
    );
    expect(stickerAPlacement.left, 0.0);
    expect(stickerAPlacement.top, 0.0);
    expect(stickerBPlacement.right, 0.0);
    expect(stickerBPlacement.top, 0.0);

    expect(find.byKey(const ValueKey('tagra-sticker-0')), findsOneWidget);
    expect(find.text('A SIDE NAME'), findsOneWidget);
    expect(find.text('B SIDE NAME'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString(_projectKey)!) as Map;
    expect(saved['selectedStylishFrame'], editor.selectedStylishFrame);
    expect(saved['vsStyle'], 'Royal Gold');
    expect(saved['letterOverlays'], hasLength(2));
    expect(saved['tagraStickerOverlays'], hasLength(1));
    expect(saved['leftVotingSticker'], 'vector:bear');
    expect(saved['rightVotingSticker'], 'vector:elephant');
    expect(saved['photoBackgrounds'], {'a': 'Pearl', 'b': 'Black'});

    // A fresh Editor instance must restore every part of the first-launch design.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      final restored = tester.state(find.byType(Editor)) as dynamic;
      await (restored.projectRestoreFuture as Future<void>).timeout(
        const Duration(seconds: 5),
      );
      await (restored.projectSaveFuture as Future<void>).timeout(
        const Duration(seconds: 5),
      );
    });
    await tester.pumpAndSettle();

    final restored = tester.state(find.byType(Editor)) as dynamic;
    expect(
      restored.selectedStylishFrame,
      'assets/stylish_frames/12_golden_border_frame.png',
    );
    expect(
      restored.selectedASideLabel,
      'assets/label_bars/a_side/A_Side_Style_1.png',
    );
    expect(
      restored.selectedBSideLabel,
      'assets/label_bars/b_side/B_Side_Style_2.png',
    );
    expect(restored.letterOverlays, hasLength(2));
    expect(restored.tagraStickerOverlays, hasLength(1));
    expect(restored.leftVotingSticker, 'vector:bear');
    expect(restored.rightVotingSticker, 'vector:elephant');
    expect(
      find.text(
          'Some damaged project settings were reset. Your poster content was preserved.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('changing the central Tagra logo preserves both side emblems',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final editor = await _openFreshEditor(tester);
    final originalPosition = editor.tagraStickerOverlays[0].position as Offset;
    final originalScale = editor.tagraStickerOverlays[0].scale as double;

    editor.selectedTagraStickerIndex = 0;
    editor.addTagraStickerOverlay(
      'assets/tagra_muqabla_stickers/Tagra_Muqabla_02_Comic_Burst.png',
    );
    await tester.pumpAndSettle();

    expect(editor.tagraStickerOverlays, hasLength(1));
    expect(
      editor.tagraStickerOverlays[0].asset,
      'assets/tagra_muqabla_stickers/Tagra_Muqabla_02_Comic_Burst.png',
    );
    expect(editor.tagraStickerOverlays[0].position, originalPosition);
    expect(editor.tagraStickerOverlays[0].scale, originalScale);
    expect(editor.leftVotingSticker, 'vector:bear');
    expect(editor.rightVotingSticker, 'vector:elephant');

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
