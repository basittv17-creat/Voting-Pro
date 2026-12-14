import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/poster_signature.dart';
import 'package:voting_pro/widgets/tagra_muqabala_dart_template.dart';

void main() {
  testWidgets('Edited side names survive switching dedicated templates', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'voting_pro_project_v1': jsonEncode({
        'selectedReadyMadeTemplate': 'tagra_muqabla_blue_fire',
        'aSideLabelText': 'Team Alpha',
        'bSideLabelText': 'Team Beta',
        'templateANameEdited': true,
        'templateBNameEdited': true,
        'templatePhotoScales': {'a': 2.0, 'b': 1.5},
      }),
    });
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    final gallery = find.text('Templates');
    await tester.ensureVisible(gallery);
    await tester.tap(gallery);
    await tester.pumpAndSettle();
    final grid = find.byType(GridView);
    final tile = find.descendant(
      of: grid,
      matching: find.text('Tagra Muqabala — Amethyst Inferno'),
    );
    final scrollable = find.descendant(
      of: grid,
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(tile, 100, scrollable: scrollable);
    await Scrollable.ensureVisible(tester.element(tile), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    final state = tester.state(find.byType(Editor)) as dynamic;
    expect(state.aSideLabelText, 'Team Alpha');
    expect(state.bSideLabelText, 'Team Beta');
    final poster = tester.widget<TagraMuqabalaDartTemplate>(
      find.byType(TagraMuqabalaDartTemplate),
    );
    expect(poster.initialScaleA, 2.0);
    expect(poster.initialScaleB, 1.5);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('Only Neon VS Duel is excluded from ready-made templates', () {
    final editor = File('lib/main.dart').readAsStringSync();

    expect(editor, isNot(contains("key: 'neon_vs_duel'")));
    expect(editor, isNot(contains('Neon_VS_Duel_Template.png')));
    expect(editor, contains("key: 'royal_a_vs_b_battle'"));
    expect(editor, contains("key: 'tagra_muqabla'"));
    expect(editor, contains("key: 'tagra_muqabla_blue_fire'"));
    expect(editor, contains("key: 'tagra_amethyst_inferno'"));
    expect(editor, contains("key: 'neon_purple_showdown'"));
    expect(editor, contains("key: 'metallic_vs_battle'"));

    expect(
      File('assets/templates/Neon_VS_Duel_Template.png').existsSync(),
      isFalse,
    );
    expect(
      File('lib/widgets/neon_vs_duel_template.dart').existsSync(),
      isFalse,
    );
    expect(
      File('assets/templates/Neon_Purple_VS_Template.png').existsSync(),
      isTrue,
    );
    expect(
      File('assets/templates/Metallic_VS_Battle_Template.png').existsSync(),
      isTrue,
    );
    expect(
      File('assets/templates/Tagra_Muqabla_Template.png').existsSync(),
      isTrue,
    );
  });

  testWidgets('A removed template restores the classic canvas and saved text', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'voting_pro_project_v1': jsonEncode({
        'selectedReadyMadeTemplate': 'neon_vs_duel',
        'overlays': ['میرے ووٹ — My vote'],
        'textOverlayIds': [0],
        'textPositions': {
          '0': [20, 25],
        },
      }),
    });

    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    expect(find.byKey(const PageStorageKey('main-toolbar')), findsOneWidget);
    expect(find.text('میرے ووٹ — My vote'), findsOneWidget);
    expect(find.text('Classic Editor'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'All seventeen available templates can be selected from the gallery',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      await tester.pumpAndSettle();

      const templates = {
        'Royal Battle': true,
        'Tagra Muqabla': true,
        'Neon Purple VS': true,
        'Metallic VS Battle': true,
        'Royal Emerald — Dart Drawn': true,
        'Royal Blue': false,
        'Gold Crown': false,
        'Neon Battle': false,
        'Red & Gold': false,
        'Blue & Gold': false,
        'Tagra Muqabala — Blue vs Fire': true,
        'Tagra Muqabala — Amethyst Inferno': true,
        'Tagra Muqabla — Royal Thunder': true,
        'Tagra Muqabla — Emerald Fire': true,
        'Sapphire vs Crimson': true,
        'Emerald vs Amber': true,
        'King Number One': true,
      };
      const newStyles = {
        'Sapphire vs Crimson': TagraMuqabalaStyle.sapphireCrimson,
        'Emerald vs Amber': TagraMuqabalaStyle.emeraldAmber,
      };
      var dedicatedArtwork = false;
      for (final entry in templates.entries) {
        final gallery = find.text(
          dedicatedArtwork ? 'Templates' : 'Ready-made Templates',
        );
        await tester.ensureVisible(gallery);
        await tester.tap(gallery);
        await tester.pumpAndSettle();

        final list = find.byType(GridView);
        expect(
          tester.widget<GridView>(list).childrenDelegate.estimatedChildCount,
          templates.length,
        );
        final item = find.descendant(of: list, matching: find.text(entry.key));
        final scrollable = find.descendant(
          of: list,
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(item, 100, scrollable: scrollable);
        await Scrollable.ensureVisible(tester.element(item), alignment: 0.5);
        await tester.pumpAndSettle();
        final style = newStyles[entry.key];
        if (style != null) {
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is TagraMuqabalaDartTemplate &&
                  widget.preview &&
                  widget.style == style,
            ),
            findsOneWidget,
          );
        }
        final signature = find.byWidgetPredicate((widget) =>
            widget is CustomPaint &&
            widget.foregroundPainter is PosterSignature);
        final tile =
            find.ancestor(of: item, matching: find.byType(InkWell)).first;
        final preview = tester
            .widget<CustomPaint>(
              find.descendant(of: tile, matching: signature),
            )
            .foregroundPainter! as PosterSignature;
        expect(preview.thumbnail, isTrue);
        expect(PosterSignature.placements.containsKey(preview.id), entry.value);
        await tester.tap(item);
        await tester.pumpAndSettle();
        expect(list, findsNothing);
        final artwork = tester.widget<CustomPaint>(signature).foregroundPainter!
            as PosterSignature;
        expect(artwork.id, preview.id, reason: entry.key);
        expect(artwork.thumbnail, isFalse);
        dedicatedArtwork = entry.value;
        if (style != null) {
          final poster = tester.widget<TagraMuqabalaDartTemplate>(
            find.byType(TagraMuqabalaDartTemplate),
          );
          expect(poster.preview, isFalse);
          expect(poster.style, style);
        }
        expect(
          find.text('Classic Editor'),
          dedicatedArtwork ? findsOneWidget : findsNothing,
        );
        expect(
          find.byKey(const PageStorageKey('main-toolbar')),
          dedicatedArtwork ? findsNothing : findsOneWidget,
        );
        tester
            .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
            .removeCurrentSnackBar();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );
}
