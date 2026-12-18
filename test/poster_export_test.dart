import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot/screenshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/editor_options_panel.dart';
import 'package:voting_pro/widgets/poster_guides.dart';

void main() {
  testWidgets(
      'Poster capture produces the same PNG with text selected or deselected', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'voting_pro_project_v1': jsonEncode({
        'overlays': ['Vote — ووٹ'],
        'textOverlayIds': [0],
        'showVs': false,
        'textPositions': {
          '0': [70, 55],
        },
        'textColors': {'0': 0xFF00E5FF},
        'textGlowStrengths': {'0': 25.0},
      }),
    });
    tester.view.physicalSize = const Size(640, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();

    final plain = await _capturePoster(tester);
    final art = tester.getRect(find.byKey(const ValueKey('poster-artwork')));
    final capture = tester.getRect(find.byType(Screenshot));
    expect(capture.bottom, closeTo(art.bottom, 0.01));
    expect(capture.height - art.height, closeTo(art.width / 8, 0.01));
    final png = ByteData.sublistView(plain);
    final width = png.getUint32(16);
    final height = png.getUint32(20);
    expect(height, closeTo(width * capture.height / capture.width, 3));
    expect(plain.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);

    await tester.tap(find.text('Vote — ووٹ'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.delete), findsOneWidget);
    final selected = await _capturePoster(tester);
    expect(selected, orderedEquals(plain));
    expect(find.byIcon(Icons.delete), findsOneWidget);
    final state = tester.state(find.byType(Editor)) as dynamic;
    state.openTextTools();
    await tester.pumpAndSettle();
    state.editTextBackground();
    await tester.pumpAndSettle();
    final dock = find.byKey(const ValueKey('text-background-dock'));
    final poster = find.byType(Screenshot);
    final posterBounds = tester.getRect(poster);
    final dockBounds = tester.getRect(dock);
    expect(await _capturePoster(tester), orderedEquals(plain));
    expect(tester.getRect(poster), posterBounds);
    expect(tester.getRect(dock), dockBounds);
    expect(find.byIcon(Icons.delete), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Story PNG has social dimensions and leaves out layout guides',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'voting_pro_project_v1': jsonEncode({
        'overlays': ['Vote'],
        'textOverlayIds': [0],
        'showVs': false,
      }),
    });
    tester.view.physicalSize = const Size(393, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();

    final toolbar = find.byKey(const PageStorageKey('main-toolbar'));
    final canvas = find.descendant(of: toolbar, matching: find.text('Canvas'));
    await tester.ensureVisible(canvas);
    await tester.tap(canvas);
    await tester.pumpAndSettle();

    final panel = find.byType(EditorOptionsPanel);
    final story = find.descendant(
      of: panel,
      matching: find.widgetWithText(ChoiceChip, 'Story 9:16'),
    );
    await tester.ensureVisible(story);
    await tester.tapAt(tester.getCenter(story));
    await tester.pumpAndSettle();
    final plain = await _capturePoster(tester);
    final header = ByteData.sublistView(plain);
    expect(header.getUint32(16), closeTo(1080, 1));
    // The original 1080 × 1920 artwork is unchanged; the 8:1 brand strip
    // adds 135 pixels above it in the exported PNG.
    final artwork = find.byKey(const ValueKey('poster-artwork'));
    final artSize = tester.getSize(artwork);
    expect(artSize.width / artSize.height, closeTo(9 / 16, 0.001));
    expect(header.getUint32(20), closeTo(2055, 1));

    final guidesChip = find.widgetWithText(FilterChip, 'Show layout guides');
    await tester.ensureVisible(guidesChip);
    await tester.tapAt(tester.getCenter(guidesChip));
    await tester.pumpAndSettle();
    final guides = find.byType(PosterGuides);
    expect(tester.widget<PosterGuides>(guides).story, isTrue);
    expect(tester.getRect(guides), tester.getRect(artwork));
    expect(
      find.descendant(of: find.byType(Screenshot), matching: guides),
      findsNothing,
    );
    expect(await _capturePoster(tester), orderedEquals(plain));
    expect(guides, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<Uint8List> _capturePoster(WidgetTester tester) async {
  final state = tester.state(find.byType(Editor)) as dynamic;
  final result = await tester.runAsync(() async {
    final capture = state.capturePosterWithoutControls() as Future<Uint8List?>;
    await tester.pump();
    return capture.timeout(const Duration(seconds: 8));
  });
  await tester.pumpAndSettle();
  return result!;
}
