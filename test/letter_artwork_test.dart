import 'dart:io';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart' show Editor;
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/widgets/letter_artwork.dart';
import 'package:voting_pro/widgets/letter_paths.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Replacing letters keeps their transforms and independent selection',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 820);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      await tester.pumpAndSettle();
      final dynamic state = tester.state(find.byType(Editor));
      for (final id in letterPaths.keys) {
        final a = id.startsWith('assets/a_');
        final index = a ? 0 : 1;
        state.letterOverlays[index].position = const Offset(21, 37);
        state.letterOverlays[index].scale = 1.4;
        state.addLetterStyleOverlay(id, a);
        await tester.pump();
        expect(state.letterOverlays.length, 2);
        expect(state.selectedLetterOverlayIndex, index);
        expect(state.letterOverlays[index].asset, id);
        expect(state.letterOverlays[index].position, const Offset(21, 37));
        expect(state.letterOverlays[index].scale, 1.4);
        expect(tester.takeException(), isNull);
      }
      state.deleteSelectedLetterOverlay();
      await tester.pump();
      expect(state.letterOverlays.length, 1);
      expect(state.selectedLetterOverlayIndex, isNull);
    },
  );
  for (final side in ['A', 'B']) {
    for (var i = 1; i <= 10; i++) {
      final name = '${side}_Style_${i.toString().padLeft(2, '0')}.png';
      final id = 'assets/${side.toLowerCase()}_letter_styles/$name';
      test('Render legacy letter $name', () async {
        expect(letterPaths, contains(id));
        final size = LetterPainter.bounds(id);
        final recorder = ui.PictureRecorder();
        LetterPainter(id).paint(ui.Canvas(recorder), size);
        final picture = recorder.endRecording();
        final image = await picture.toImage(
          size.width.toInt(),
          size.height.toInt(),
        );
        final data = (await image.toByteData())!.buffer.asUint8List();
        var opaque = 0;
        for (var j = 3; j < data.length; j += 4) {
          if (data[j] > 128) opaque++;
        }
        expect(opaque, inInclusiveRange(9000, 58000));
        const output = String.fromEnvironment('LETTER_OUTPUT');
        if (output.isNotEmpty) {
          File('$output/$name').writeAsBytesSync(
            (await image.toByteData(format: ui.ImageByteFormat.png))!
                .buffer
                .asUint8List(),
          );
        }
        image.dispose();
        picture.dispose();
      });
    }
  }
}
