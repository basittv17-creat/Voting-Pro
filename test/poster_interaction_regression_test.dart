import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/dart_versus_battle_template.dart';
import 'package:voting_pro/widgets/metallic_vs_battle_template.dart';
import 'package:voting_pro/widgets/tagra_arena.dart';
import 'package:voting_pro/widgets/tagra_sticker_artwork.dart';

void main() {
  testWidgets('Ready-made portrait slots fit the complete source image', (
    tester,
  ) async {
    final source = File('test/goldens/premium_vs_artwork.png');
    for (final template in <Widget>[
      DartVersusBattleTemplate(
        photoA: source,
        photoB: source,
        nameA: 'A',
        nameB: 'B',
        onPickPhoto: (_) {},
        onEditName: (_) {},
      ),
      MetallicVsBattleTemplate(
        photoA: source,
        photoB: source,
        nameA: 'A',
        nameB: 'B',
        onPickPhoto: (_) {},
        onEditName: (_) {},
      ),
      for (final arena in TagraArena.values)
        TagraArenaPoster(
          arena: arena,
          urdu: false,
          photoA: source,
          photoB: source,
        ),
    ]) {
      await tester.pumpWidget(MaterialApp(home: template));
      final photos = tester
          .widgetList<Image>(find.byType(Image))
          .where((image) => image.image is FileImage);
      expect(photos, hasLength(2));
      expect(photos.every((image) => image.fit == BoxFit.contain), isTrue);
    }
  });

  testWidgets('An enlarged Tagra sticker only intercepts taps on its artwork', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'voting_pro_project_v1': jsonEncode({
        'letterOverlays': [
          {
            'asset': 'assets/b_letter_styles/B_Style_01.png',
            'sideA': false,
            'position': [200, 100],
            'scale': 1.0,
          },
        ],
        'tagraStickerOverlays': [
          {
            'asset':
                'assets/tagra_muqabla_stickers/Tagra_Muqabla_01_Royal_Gold.png',
            'position': [50, 80],
            'scale': 2.0,
          },
        ],
        'showVs': false,
      }),
    });
    tester.view.physicalSize = const Size(688, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    final sticker = find.byType(TagraStickerArtwork);
    final origin = tester.getTopLeft(sticker);
    await tester.tapAt(origin + const Offset(185, 65));
    await tester.pumpAndSettle();
    final editor = tester.state(find.byType(Editor)) as dynamic;
    expect(editor.selectedTagraStickerIndex, 0);
    expect(editor.selectedLetterOverlayIndex, isNull);

    // This point is inside the selected sticker's bounds but outside its art.
    await tester.tapAt(origin + const Offset(211, 38));
    await tester.pumpAndSettle();
    expect(editor.selectedTagraStickerIndex, isNull);
    expect(editor.selectedLetterOverlayIndex, 0);
  });

  testWidgets('A small Tagra sticker has a full-size corner delete control', (
    tester,
  ) async {
    const key = 'voting_pro_project_v1';
    const first =
        'assets/tagra_muqabla_stickers/Tagra_Muqabla_01_Royal_Gold.png';
    const second =
        'assets/tagra_muqabla_stickers/Tagra_Muqabla_02_Comic_Burst.png';
    SharedPreferences.setMockInitialValues({
      key: jsonEncode({
        'tagraStickerOverlays': [
          {
            'asset': first,
            'position': [50, 80],
            'scale': 0.2,
          },
          {
            'asset': second,
            'position': [180, 90],
            'scale': 1.0,
          },
        ],
        'showVs': false,
      }),
    });
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    final delete = find.byKey(const ValueKey('delete-tagra-sticker'));
    final firstSticker = find.byKey(const ValueKey('tagra-sticker-0'));
    expect(delete, findsNothing);
    // The same painted point used by the enlarged-sticker hit-test.
    await tester.tapAt(
      tester.getTopLeft(firstSticker) + const Offset(18.5, 6.5),
    );
    await tester.pumpAndSettle();
    expect(delete, findsOneWidget);
    expect(tester.getSize(delete), const Size.square(44));
    await tester.tap(delete);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    final remaining = tester.widgetList<TagraStickerArtwork>(
      find.byType(TagraStickerArtwork),
    );
    expect(remaining.map((sticker) => sticker.stickerId), [second]);
    expect(delete, findsNothing);
    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString(key)!) as Map<String, dynamic>;
    expect(
      (saved['tagraStickerOverlays'] as List).map((item) => item['asset']),
      [second],
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<TagraStickerArtwork>(find.byType(TagraStickerArtwork))
          .map((sticker) => sticker.stickerId),
      [second],
    );
    expect(delete, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
