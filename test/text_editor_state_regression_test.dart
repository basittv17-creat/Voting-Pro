import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/advanced_text_overlay.dart';

const _projectKey = 'voting_pro_project_v1';

void main() {
  for (final removeSticker in [false, true]) {
    testWidgets(
        'Deleting an earlier ${removeSticker ? 'sticker' : 'text layer'} keeps untouched text in place',
        (
      tester,
    ) async {
      const heading = 'Untouched title';
      final first = removeSticker ? '⭐' : 'First';
      SharedPreferences.setMockInitialValues({
        _projectKey: jsonEncode({
          'overlays': [first, heading],
          'textOverlayIds': [if (!removeSticker) 0, 1],
          'stickerOverlayIds': [if (removeSticker) 0],
          'showVs': false,
        }),
      });
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      await tester.pumpAndSettle();

      final original = tester.getRect(find.text(heading));
      await tester.tap(find.text(first));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      final dynamic editor = tester.state(find.byType(Editor));
      if (removeSticker) {
        editor.deleteSelectedSticker();
      } else {
        editor.deleteSelectedText(targetIndex: 0);
      }
      await tester.pumpAndSettle();
      expect(find.text(first), findsNothing);
      expect(tester.getRect(find.text(heading)), original);

      editor.undoTextEdit();
      await tester.pumpAndSettle();
      expect(find.text(first), findsOneWidget);
      expect(tester.getRect(find.text(heading)), original);
      editor.redoTextEdit();
      await tester.pumpAndSettle();
      expect(find.text(first), findsNothing);
      expect(tester.getRect(find.text(heading)), original);

      await tester.runAsync(() async {
        editor.didChangeAppLifecycleState(AppLifecycleState.inactive);
        await (editor.projectSaveFuture as Future<void>).timeout(
          const Duration(seconds: 5),
        );
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text(heading)), original);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'Custom Color dismissals preserve redo; Done applies a single edit', (
    tester,
  ) async {
    const heading = 'Color sample';
    const original = Color(0xFFFF0000);
    SharedPreferences.setMockInitialValues({
      _projectKey: jsonEncode({
        'overlays': [heading],
        'textOverlayIds': [0],
        'textColors': {'0': 0xFFFF0000},
        'showVs': false,
      }),
    });
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(heading));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    final dynamic editor = tester.state(find.byType(Editor));
    Color? foreground() => tester
        .widget<AdvancedTextOverlay>(
          find.byType(AdvancedTextOverlay),
        )
        .style
        .color;
    editor.resetSelectedTextStyle();
    await tester.pumpAndSettle();
    expect(foreground(), Colors.white);
    editor.undoTextEdit();
    await tester.pumpAndSettle();
    expect(foreground(), original);

    Future<void> openColor() async {
      if (find.byTooltip('Custom').evaluate().isEmpty) {
        editor.chooseTextColor();
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Custom'));
      await tester.pumpAndSettle();
      expect(find.text('Custom Color'), findsOneWidget);
    }

    Future<void> selectBrightness(double value) async {
      final sliders = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(Slider),
      );
      tester.widget<Slider>(sliders.last).onChanged!(value);
      await tester.pumpAndSettle();
    }

    Future<void> done() async {
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
    }

    await openColor();
    await done();
    editor.redoTextEdit();
    await tester.pumpAndSettle();
    expect(foreground(), Colors.white,
        reason: 'Opening the dialog is not a text edit');

    editor.undoTextEdit();
    await tester.pumpAndSettle();
    for (final dismiss in ['Cancel', 'Back', 'outside']) {
      await openColor();
      await selectBrightness(.25);
      if (dismiss == 'Cancel') {
        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      } else if (dismiss == 'Back') {
        await tester.binding.handlePopRoute();
      } else {
        await tester.tapAt(const Offset(5, 5));
      }
      await tester.pumpAndSettle();
      expect(find.text('Custom Color'), findsNothing);
      expect(foreground(), original);
      editor.redoTextEdit();
      await tester.pumpAndSettle();
      expect(foreground(), Colors.white, reason: '$dismiss preserves redo');
      editor.undoTextEdit();
      await tester.pumpAndSettle();
    }

    await openColor();
    await selectBrightness(.25);
    await selectBrightness(.5);
    expect(foreground(), original, reason: 'Only Done changes the poster');
    await done();
    final changed = foreground();
    expect(changed, isNot(original));
    editor.undoTextEdit();
    await tester.pumpAndSettle();
    expect(foreground(), original,
        reason: 'All slider changes form one undo step');
    editor.redoTextEdit();
    await tester.pumpAndSettle();
    expect(foreground(), changed);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
