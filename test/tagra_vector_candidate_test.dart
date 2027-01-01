import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/artwork/tagra_candidates/tagra_vector_painter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('candidate registry contains every Tagra sticker', () {
    expect(tagraVectorCandidates.length, 12);
  });

  for (final entry in tagraVectorCandidates.entries) {
    test('native-size candidate fidelity: ${entry.key}', () async {
      final artwork = entry.value;
      final data = await rootBundle.load(
        'assets/tagra_muqabla_stickers/${entry.key}',
      );
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final frame = await codec.getNextFrame();
      final original = frame.image;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      TagraVectorPainter(artwork).paint(
        canvas,
        Size(artwork.width.toDouble(), artwork.height.toDouble()),
      );
      final picture = recorder.endRecording();
      final candidate = await picture.toImage(artwork.width, artwork.height);
      try {
        expect(candidate.width, original.width);
        expect(candidate.height, original.height);
        final a = (await original.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        final b = (await candidate.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        var squared = 0;
        var alphaMismatch = 0;
        for (var i = 0; i < a.lengthInBytes; i++) {
          final difference = a.getUint8(i) - b.getUint8(i);
          squared += difference * difference;
          if (i % 4 == 3 && difference != 0) alphaMismatch++;
        }
        final rmse = math.sqrt(squared / a.lengthInBytes);
        // Preliminary numerical gates, not visual sign-off.
        expect(alphaMismatch, 0, reason: 'Transparency must remain exact');
        expect(rmse, lessThanOrEqualTo(10), reason: 'Native RGBA RMSE');
      } finally {
        original.dispose();
        codec.dispose();
        candidate.dispose();
        picture.dispose();
      }
    });
  }
}
