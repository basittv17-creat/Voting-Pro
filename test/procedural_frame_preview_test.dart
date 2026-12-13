import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/widgets/frame_paths.dart';
import 'package:voting_pro/widgets/procedural_frame_preview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('All twelve historic frame identifiers are supported', () {
    expect(ProceduralFrame.values, hasLength(12));
    expect(stylishFramePaths, hasLength(12));
    for (final frame in ProceduralFrame.values) {
      expect(ProceduralFrame.forAsset(frame.asset), frame);
      expect(stylishFramePaths[frame.asset], isNotEmpty);
    }
  });

  testWidgets('Gallery and poster use vector artwork even with preview off',
      (tester) async {
    for (final frame in ProceduralFrame.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 80,
              height: 60,
              child: FrameArtwork(
                frame.asset,
                fit: BoxFit.contain,
                preview: false,
                thumbnail: true,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(Image), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint &&
              widget.painter is ProceduralFramePainter,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });

  for (final frame in ProceduralFrame.values) {
    test('Render and compare ${frame.name}', () async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      ProceduralFramePainter(frame).paint(
        canvas,
        ProceduralFramePainter.referenceSize,
      );
      final picture = recorder.endRecording();
      final candidate = await picture.toImage(1200, 900);
      try {
        final b = (await candidate.toByteData())!.buffer.asUint8List();
        final center = (450 * 1200 + 600) * 4;
        expect(b[center + 3], 0, reason: 'Portrait area must stay transparent');
        expect(b.any((channel) => channel > 200), isTrue);
        final reference = Platform.environment['FRAME_REFERENCE_DIR'];
        if (reference != null) {
          final bytes = await File('$reference/${frame.asset}').readAsBytes();
          final codec = await ui.instantiateImageCodec(bytes);
          final original = (await codec.getNextFrame()).image;
          try {
            expect(original.width, candidate.width);
            expect(original.height, candidate.height);
            final a = (await original.toByteData())!.buffer.asUint8List();
            var referenceInk = 0;
            var difference = 0;
            for (var i = 0; i < a.length; i++) {
              referenceInk += a[i];
              difference += (a[i] - b[i]).abs();
            }
            final error = difference / referenceInk;
            debugPrint('${frame.name}: relative pixel error $error');
            expect(error, lessThan(0.20));
          } finally {
            original.dispose();
            codec.dispose();
          }
        }
        final output = Platform.environment['FRAME_OUTPUT'];
        if (output != null) {
          final name = frame.asset.split('/').last;
          final png = (await candidate.toByteData(
            format: ui.ImageByteFormat.png,
          ))!
              .buffer
              .asUint8List();
          await File('$output/$name').writeAsBytes(png);
        }
      } finally {
        candidate.dispose();
        picture.dispose();
      }
    });
  }
}
