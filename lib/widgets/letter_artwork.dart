import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'letter_paths.dart';

/// Historical asset names remain stable project IDs.
class LetterArtwork extends StatelessWidget {
  const LetterArtwork(this.asset, {super.key});
  final String asset;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.contain,
      child: CustomPaint(
        size: LetterPainter.bounds(asset),
        painter: LetterPainter(asset),
        isComplex: true,
      ),
    );
  }
}

class LetterPainter extends CustomPainter {
  LetterPainter(this.asset);
  final String asset;
  static Size bounds(String id) =>
      Size(id.endsWith('_03.png') || id.endsWith('_08.png') ? 292 : 291, 209);

  // At most twenty immutable vector display lists, shared across poster
  // instances, gallery thumbnails and high-resolution exports.
  static final _pictures = <String, ui.Picture>{};

  ui.Picture _record() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(.25);
    for (final line in letterPaths[asset]!.trim().split('\n')) {
      final path = Path()..fillType = PathFillType.evenOdd;
      for (final ring in line.substring(13).split('/')) {
        final points = ring.split(' ').map(double.parse).toList();
        path.moveTo(points[0], points[1]);
        for (var i = 2; i < points.length; i += 2) {
          path.lineTo(points[i], points[i + 1]);
        }
        path.close();
      }
      Color color(int offset) => Color(
            0xff000000 |
                int.parse(line.substring(offset, offset + 6), radix: 16),
          );
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 836), [
            color(0),
            color(6),
          ]),
      );
    }
    return recorder.endRecording();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final source = bounds(asset);
    canvas.save();
    canvas.scale(size.width / source.width, size.height / source.height);
    canvas.drawPicture(_pictures.putIfAbsent(asset, _record));
    canvas.restore();
  }

  @override
  bool shouldRepaint(LetterPainter oldDelegate) => asset != oldDelegate.asset;
}
