import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:screenshot/screenshot.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/text_background_plate.dart';

void main() {
  testWidgets(
      'Each background edge moves independently without moving Urdu text', (
    tester,
  ) async {
    const projectKey = 'voting_pro_project_v1';
    const name = 'تگڑا مقابلہ پاکستان';
    SharedPreferences.setMockInitialValues({
      projectKey: jsonEncode({
        'overlays': [name, 'Other text'],
        'textOverlayIds': [0, 1],
        'textPositions': {
          '0': [90, 75],
          '1': [30, 260],
        },
        'textBgDesigns': {'0': 'Royal Gold', '1': 'solid'},
        'textBgColors': {'0': 0xFF6A420E, '1': 0xFF442299},
        'textBgPaddings': {'0': 12.0},
        'showVs': false,
      }),
    });
    tester.view.physicalSize = const Size(540, 940);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    final text = find.text(name);
    await tester.tap(text);
    await tester.pump(const Duration(milliseconds: 400));
    final dynamic editor = tester.state(find.byType(Editor));
    editor.openTextTools();
    editor.editTextBackground();
    await tester.pumpAndSettle();

    Finder plateFor(String design) => find.descendant(
          of: find.byType(Screenshot),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is TextBackgroundPlate && widget.design == design,
          ),
        );
    EdgeInsets edges([String design = 'Royal Gold']) =>
        tester.widget<TextBackgroundPlate>(plateFor(design)).edgeAdjustments;
    final glyphBounds = tester.getRect(text);
    final originalPlate = tester.getRect(plateFor('Royal Gold'));
    final before = await _capture(tester);
    Finder handle(String name) => find.byKey(
          ValueKey('text-background-edge-$name'),
        );
    for (final side in ['top', 'right', 'bottom', 'left']) {
      expect(handle(side), findsOneWidget);
    }
    Future<void> drag(String side, Offset delta) async {
      final finder = handle(side);
      expect(finder.hitTestable(), findsOneWidget,
          reason: '$side is reachable');
      final gesture = await tester.startGesture(tester.getCenter(finder));
      for (var step = 0; step < 4; step++) {
        await gesture.moveBy(delta / 4);
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(text), glyphBounds,
          reason: '$side cannot move text');
      expect(tester.getRect(plateFor('Royal Gold')), originalPlate);
      expect(edges('solid'), EdgeInsets.zero,
          reason: 'Only selected text changes');
    }

    await drag('top', const Offset(0, 26)); // Inward.
    final top = edges().top;
    expect(top, lessThan(0));
    expect(edges().copyWith(top: 0), EdgeInsets.zero);
    await drag('right', const Offset(-25, 0)); // Inward.
    final right = edges().right;
    expect(right, lessThan(0));
    expect(edges(), EdgeInsets.fromLTRB(0, top, right, 0));
    await drag('bottom', const Offset(0, 25)); // Outward.
    final bottom = edges().bottom;
    expect(bottom, greaterThan(0));
    expect(edges(), EdgeInsets.fromLTRB(0, top, right, bottom));
    await drag('left', const Offset(-26, 0)); // Outward.
    final adjusted = edges();
    expect(adjusted.left, greaterThan(0));
    expect(
        adjusted.copyWith(left: 0), EdgeInsets.fromLTRB(0, top, right, bottom));

    editor.undoTextEdit();
    await tester.pumpAndSettle();
    expect(edges(), adjusted.copyWith(left: 0));
    editor.redoTextEdit();
    await tester.pumpAndSettle();
    expect(edges(), adjusted);

    final resized = await _capture(tester);
    expect(resized, isNot(orderedEquals(before)),
        reason: 'The plate changes in PNG');
    expect(handle('top'), findsOneWidget,
        reason: 'Editor controls return after export');
    final back = find.descendant(
      of: find.byKey(const ValueKey('text-background-toolbar')),
      matching: find.text('Back'),
    );
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(handle('top'), findsNothing);
    expect(await _capture(tester), orderedEquals(resized),
        reason: 'Handles are never exported');

    await tester.runAsync(() async {
      editor.didChangeAppLifecycleState(AppLifecycleState.inactive);
      await (editor.projectSaveFuture as Future<void>)
          .timeout(const Duration(seconds: 5));
    });
    final prefs = await SharedPreferences.getInstance();
    final saved =
        jsonDecode(prefs.getString(projectKey)!) as Map<String, dynamic>;
    expect(saved['textBgEdges'], {
      '0': [adjusted.left, adjusted.top, adjusted.right, adjusted.bottom],
    });
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    expect(edges(), adjusted);
    expect(edges('solid'), EdgeInsets.zero);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<Uint8List> _capture(WidgetTester tester) async {
  final dynamic editor = tester.state(find.byType(Editor));
  late Uint8List? bytes;
  await tester.runAsync(() async {
    final capture = editor.capturePosterWithoutControls() as Future<Uint8List?>;
    await tester.pump(const Duration(milliseconds: 250));
    bytes = await capture.timeout(const Duration(seconds: 8));
  });
  await tester.pumpAndSettle();
  return bytes!;
}
