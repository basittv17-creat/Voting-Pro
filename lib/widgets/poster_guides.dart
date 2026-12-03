import 'package:flutter/material.dart';

/// Guides are visible only while editing and do not capture pointer events.
class PosterGuides extends StatelessWidget {
  const PosterGuides({super.key, required this.story});

  final bool story;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(painter: _GuidePainter(story)),
      );
}

class _GuidePainter extends CustomPainter {
  const _GuidePainter(this.story);

  final bool story;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final safeArea = Rect.fromLTRB(
      size.width * .08,
      size.height * (story ? .14 : .08),
      size.width * .92,
      size.height * (story ? .80 : .92),
    );
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(bounds)
        ..addRect(safeArea),
      Paint()..color = const Color(0x66000000),
    );
    final outline = Paint()..style = PaintingStyle.stroke;
    canvas.drawRect(
        safeArea,
        outline
          ..color = Colors.black
          ..strokeWidth = 3);
    canvas.drawRect(
        safeArea,
        outline
          ..color = Colors.white
          ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_GuidePainter oldDelegate) => story != oldDelegate.story;
}
