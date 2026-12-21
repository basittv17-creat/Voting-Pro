import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Rectangles use normalized coordinates in the displayed image orientation.
/// This detects a face's location, never its identity.
abstract class FaceCenteringDetector {
  Future<List<ui.Rect>> detect(ui.Image image);
}

class AndroidFaceCenteringDetector implements FaceCenteringDetector {
  const AndroidFaceCenteringDetector();
  static const _channel = MethodChannel('voting_pro/face_centering');
  static const maxImageSide = 1600;

  static bool get supported => !kIsWeb && Platform.isAndroid;

  @override
  Future<List<ui.Rect>> detect(ui.Image image) async {
    if (!supported) throw UnsupportedError('Android face centering only');
    // Render the same decoded pixels that Flutter displays. This also handles
    // EXIF orientation and avoids sending a full-resolution photo over a channel.
    final factor = math.min(
      1.0,
      maxImageSide / math.max(image.width, image.height),
    );
    final width = math.max(1, (image.width * factor).round());
    final height = math.max(1, (image.height * factor).round());
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final destination = ui.Rect.fromLTWH(
      0, 0, width.toDouble(), height.toDouble(),
    );
    // Composite transparent cutouts on a neutral opaque surface.
    canvas.drawColor(const ui.Color(0xff808080), ui.BlendMode.src);
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      destination,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    ui.Image? reduced;
    try {
      reduced = await picture.toImage(width, height);
      final png = await reduced.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw StateError('Could not prepare image');
      final response = await _channel.invokeListMethod<Object?>(
        'detect',
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
      ).timeout(const Duration(seconds: 20));
      final faces = <ui.Rect>[];
      for (final item in response ?? const []) {
        if (item is! List || item.length != 4 ||
            item.any((value) => value is! num)) continue;
        final values = item.cast<num>().map((value) => value.toDouble()).toList();
        faces.add(ui.Rect.fromLTRB(values[0], values[1], values[2], values[3]));
      }
      return faces;
    } finally {
      reduced?.dispose();
      picture.dispose();
    }
  }
}

/// Select the largest visible face. If areas tie, prefer the one nearer the
/// image centre. Ignore malformed and off-image detections.
ui.Rect? primaryFace(Iterable<ui.Rect> detections) {
  final unit = const ui.Rect.fromLTWH(0, 0, 1, 1);
  ui.Rect? best;
  double area = 0;
  double distance = double.infinity;
  for (final candidate in detections) {
    if (!candidate.isFinite || candidate.isEmpty) continue;
    final clipped = candidate.intersect(unit);
    if (clipped.isEmpty) continue;
    final size = clipped.width * clipped.height;
    final proximity = (clipped.center - const ui.Offset(.5, .5)).distanceSquared;
    if (size > area + 1e-9 ||
        ((size - area).abs() <= 1e-9 && proximity < distance)) {
      best = clipped;
      area = size;
      distance = proximity;
    }
  }
  return best;
}

enum FaceCenteringResult { centered, noFace, canceled, unavailable }
