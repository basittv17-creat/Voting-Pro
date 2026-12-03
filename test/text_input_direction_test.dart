import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/app_language.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/advanced_text_overlay.dart';

void main() {
  tearDown(() => AppLanguage.current = 'en');

  testWidgets('Add Text follows the typed script in an Urdu interface', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.current = 'ur';
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();

    final textMode = find.text(AppLanguage.tr('Text'));
    await tester.ensureVisible(textMode);
    await tester.tap(textMode);
    await tester.pumpAndSettle();

    final addText = find.text(AppLanguage.tr('Add Text'));
    await tester.ensureVisible(addText);
    await tester.tap(addText);
    await tester.pumpAndSettle();

    final field = find.byType(TextField);
    TextField input() => tester.widget<TextField>(field);

    expect(input().textDirection, TextDirection.rtl);
    expect(input().textAlign, TextAlign.right);

    await tester.enterText(field, 'Voting Pro');
    await tester.pumpAndSettle();
    expect(input().textDirection, TextDirection.ltr);
    expect(input().textAlign, TextAlign.left);

    await tester.enterText(field, 'वोटिंग प्रो');
    await tester.pumpAndSettle();
    expect(input().textDirection, TextDirection.ltr);
    expect(input().textAlign, TextAlign.left);

    await tester.enterText(field, 'ووٹنگ پرو');
    await tester.pumpAndSettle();
    expect(input().textDirection, TextDirection.rtl);
    expect(input().textAlign, TextAlign.right);

    await tester.tap(
      find.widgetWithText(FilledButton, AppLanguage.tr('Add')),
    );
    await tester.pumpAndSettle();

    final overlay = tester.widget<AdvancedTextOverlay>(
      find.byType(AdvancedTextOverlay),
    );
    expect(overlay.text, 'ووٹنگ پرو');
    expect(overlay.direction, TextDirection.rtl);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Edit Text changes direction as the replacement text changes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'voting_pro_project_v1': jsonEncode({
        'overlays': ['Voting Pro'],
        'textOverlayIds': [0],
        'textPositions': {
          '0': [30, 35],
        },
      }),
    });
    AppLanguage.current = 'ur';
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();

    final selectedOverlay = find.byKey(const ValueKey('text-overlay-0'));
    expect(selectedOverlay, findsOneWidget);
    final renderedText = find.descendant(
      of: selectedOverlay,
      matching: find.byType(AdvancedTextOverlay),
    );
    expect(renderedText, findsOneWidget);
    await tester.ensureVisible(renderedText);
    await tester.tap(renderedText);
    await tester.pumpAndSettle();

    final textMode = find.text(AppLanguage.tr('Text'));
    await tester.ensureVisible(textMode);
    await tester.tap(textMode);
    await tester.pumpAndSettle();

    final editText = find.text(AppLanguage.tr('Edit Text'));
    await tester.ensureVisible(editText);
    await tester.tap(editText);
    await tester.pumpAndSettle();

    final field = find.byType(TextFormField);
    final editable = find.byType(EditableText);
    EditableText input() => tester.widget<EditableText>(editable);

    expect(input().textDirection, TextDirection.ltr);
    expect(input().textAlign, TextAlign.left);

    await tester.enterText(field, 'ووٹنگ پرو');
    await tester.pumpAndSettle();
    expect(input().textDirection, TextDirection.rtl);
    expect(input().textAlign, TextAlign.right);

    await tester.enterText(field, 'Voting Pro');
    await tester.pumpAndSettle();
    expect(input().textDirection, TextDirection.ltr);
    expect(input().textAlign, TextAlign.left);

    await tester.enterText(field, 'ووٹنگ پرو');
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, AppLanguage.tr('Save')),
    );
    await tester.pumpAndSettle();

    final overlay = tester.widget<AdvancedTextOverlay>(
      find.byType(AdvancedTextOverlay),
    );
    expect(overlay.text, 'ووٹنگ پرو');
    expect(overlay.direction, TextDirection.rtl);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Overlapping text stays editable through the layer list and undo',
      (
    tester,
  ) async {
    AppLanguage.current = 'en';
    SharedPreferences.setMockInitialValues({
      'voting_pro_project_v1': jsonEncode({
        'overlays': ['Postal Vote', 'Election Day'],
        'textOverlayIds': [0, 1],
        'textPositions': {
          '0': [35, 45],
          '1': [35, 45],
        },
        'boldTextOverlayIds': [0],
      }),
    });
    tester.view.physicalSize = const Size(320, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();

    Future<void> tapTool(String label) async {
      final tool = find.widgetWithText(InkWell, label);
      await tester.ensureVisible(tool);
      await tester.tapAt(tester.getCenter(tool));
      await tester.pumpAndSettle();
    }

    await tester.ensureVisible(find.text('Text'));
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tapTool('Edit Text');
    await tester.tap(find.widgetWithText(ListTile, 'Election Day'));
    await tester.pumpAndSettle();

    final save = find.widgetWithText(FilledButton, 'Save');
    final field = find.byType(TextFormField);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(field, '  ');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(field, 'Voting Day');
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(field, findsNothing);

    await tapTool('Text Layers');
    final older = find.widgetWithText(ListTile, 'Postal Vote');
    await tester.tap(older);
    await tester.pumpAndSettle();
    final state = tester.state(find.byType(Editor)) as dynamic;
    expect(state.selectedTextIndex, 0);
    expect(state.overlays, ['Postal Vote', 'Voting Day']);

    await tapTool('Layout');
    final textCase = find.text('Text case');
    await tester.ensureVisible(textCase);
    await tester.tap(textCase);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'UPPERCASE'));
    await tester.pumpAndSettle();
    expect(state.overlays, ['POSTAL VOTE', 'Voting Day']);
    expect(state.boldTextOverlayIds, contains(0));

    await tapTool('Undo Text');
    expect(state.overlays, ['Postal Vote', 'Voting Day']);
    expect(tester.takeException(), isNull);
  });
}
