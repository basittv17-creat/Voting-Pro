import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/artwork/unified_artwork.dart';

Future<ui.Image> render(int w, int h, void Function(Canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(w, h);
  picture.dispose();
  return image;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('all 54 stored identifiers render at mobile, native and export sizes', () async {
    await loadUnifiedArtwork();
    final out = Directory('artwork-results')..createSync();
    final csv = File('${out.path}/metrics.csv').openWrite()
      ..writeln('asset,scale,width,height,mae,percent_over_16,alpha_mismatch,production_pass');
    final refs = Directory('test/fixtures/reference_artwork').listSync(recursive: true)
        .whereType<File>().where((f) => f.path.endsWith('.png')).toList();
    expect(refs, hasLength(54));
    try {
      for (final file in refs) {
        final id = file.path.replaceFirst('test/fixtures/reference_artwork/', 'assets/');
        final widget = decorativeArtwork(id) as SizedBox;
        final artwork = (widget.child! as FittedBox).child! as CustomPaint;
        final codec = await ui.instantiateImageCodec(await file.readAsBytes());
        final original = (await codec.getNextFrame()).image;
        final bounds = Rect.fromLTWH(0, 0, original.width.toDouble(), original.height.toDouble());
        for (final scale in [math.min(1.0, 180 / original.width), 1.0, 4.0]) {
          final w = (original.width * scale).round();
          final h = (original.height * scale).round();
          final size = Size(w.toDouble(), h.toDouble());
          final ref = await render(w, h, (c) => c.drawImageRect(original, bounds, Offset.zero & size,
              Paint()..filterQuality = FilterQuality.high));
          final drawing = await render(w, h, (c) => artwork.painter!.paint(c, size));
          final a = (await ref.toByteData())!.buffer.asUint8List();
          final b = (await drawing.toByteData())!.buffer.asUint8List();
          var total = 0, over = 0, alpha = 0, visible = 0;
          for (var i = 0; i < a.length; i += 4) {
            var maxError = 0;
            for (var ch = 0; ch < 4; ch++) {
              final error = (a[i + ch] - b[i + ch]).abs();
              total += error;
              maxError = math.max(maxError, error);
            }
            if (maxError > 16) over++;
            if (a[i + 3] != b[i + 3]) alpha++;
            if (b[i + 3] > 0) visible++;
          }
          expect(visible, greaterThan(0), reason: id);
          final mae = total / a.length, percent = over * 100 / (w * h);
          csv.writeln('$id,$scale,$w,$h,$mae,$percent,$alpha,${mae <= 1 && percent <= 1}');
          if (scale <= 1) {
            final pair = await render(w * 2, h, (c) {
              c.drawColor(const Color(0xff555555), BlendMode.src);
              c.drawImage(ref, Offset.zero, Paint());
              c.drawImage(drawing, Offset(w.toDouble(), 0), Paint());
            });
            final png = (await pair.toByteData(format: ui.ImageByteFormat.png))!;
            await File('${out.path}/${id.split('/').last}-$w.png').writeAsBytes(png.buffer.asUint8List());
            pair.dispose();
          }
          ref.dispose();
          drawing.dispose();
          await csv.flush();
        }
        original.dispose();
        codec.dispose();
      }
    } finally {
      await csv.close();
    }
  }, timeout: const Timeout(Duration(minutes: 45)));
}
