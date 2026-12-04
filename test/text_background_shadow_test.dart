import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot/screenshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/text_background_plate.dart';

void main() {
  testWidgets('Maximum background shadow does not squeeze scaled Urdu text', (
    tester,
  ) async {
    const name = 'مدثر نذر';
    SharedPreferences.setMockInitialValues({
      'voting_pro_project_v1': jsonEncode({
        'overlays': [name],
        'textOverlayIds': [0],
        'textPositions': {
          '0': [70, 35]
        },
        'textScales': {'0': 1.7},
        'textBgDesigns': {'0': 'Royal Gold'},
        'textBgColors': {'0': 0xFF6A420E},
        'textBgPaddings': {'0': 6.0},
        'textBgBorders': {'0': 5.0},
        'showVs': false,
      }),
    });
    tester.view.physicalSize = const Size(360, 800);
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

    final toolbar = find.byKey(const ValueKey('text-background-toolbar'));
    final shadow =
        find.descendant(of: toolbar, matching: find.text('Shadow Blur'));
    await tester.ensureVisible(shadow);
    await tester.pumpAndSettle();
    await tester.tap(shadow);
    await tester.pumpAndSettle();

    final plate = find.descendant(
      of: find.byType(Screenshot),
      matching: find.byType(TextBackgroundPlate),
    );
    final originalText = tester.getRect(text);
    final originalPlate = tester.getRect(plate);

    Future<Uint8List> capture() async {
      final result = await tester.runAsync(() async {
        final capture =
            editor.capturePosterWithoutControls() as Future<Uint8List?>;
        await tester.pump();
        return capture.timeout(const Duration(seconds: 8));
      });
      await tester.pumpAndSettle();
      return result!;
    }

    final before = await capture();
    final slider = tester.widget<Slider>(
      find.byKey(const ValueKey('background-slider-Shadow blur')),
    );
    slider.onChangeStart!(slider.value);
    slider.onChanged!(24);
    await tester.pumpAndSettle();

    expect(tester.widget<TextBackgroundPlate>(plate).shadowBlur, 24);
    expect(tester.getRect(text), originalText);
    expect(tester.getRect(plate), originalPlate);
    expect(await capture(), isNot(orderedEquals(before)),
        reason: 'The shadow is still rendered in the exported poster');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
