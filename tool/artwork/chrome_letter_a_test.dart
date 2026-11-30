import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'chrome_letter_a.dart';

Future<Uint8List> pixels(ui.PictureRecorder recorder, int scale) async {
  final picture = recorder.endRecording();
  final image = await picture.toImage(291 * scale, 209 * scale);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  image.dispose();
  picture.dispose();
  return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
}

void main() {
  for (final scale in [1, 4]) {
    test('Chrome A matches the reference at scale $scale', () async {
      final source = File('test/fixtures/reference_artwork/a_letter_styles/A_Style_06.png');
      final codec = await ui.instantiateImageCodec(await source.readAsBytes());
      final original = (await codec.getNextFrame()).image;
      final reference = ui.PictureRecorder();
      final bounds = ui.Rect.fromLTWH(0, 0, 291.0 * scale, 209.0 * scale);
      ui.Canvas(reference).drawImageRect(original,
          ui.Offset.zero & const ui.Size(291, 209), bounds,
          ui.Paint()..filterQuality = ui.FilterQuality.high);
      final candidate = ui.PictureRecorder();
      const ChromeLetterA().paint(ui.Canvas(candidate), bounds.size);
      final expected = await pixels(reference, scale);
      final actual = await pixels(candidate, scale);
      original.dispose();
      codec.dispose();
      var totalError = 0;
      var differing = 0;
      for (var pixel = 0; pixel < expected.length; pixel += 4) {
        var maximum = 0;
        for (var channel = 0; channel < 4; channel++) {
          final difference = (expected[pixel + channel] - actual[pixel + channel]).abs();
          maximum = math.max(maximum, difference);
          totalError += difference;
        }
        if (maximum > 16) differing++;
      }
      final mean = totalError / expected.length;
      final fraction = differing / (expected.length ~/ 4);
      debugPrint('Scale $scale: MAE $mean, pixels exceeding 16: ${fraction * 100}%');
      expect(mean <= 1 && fraction <= .01, isTrue);
    });
  }
}
