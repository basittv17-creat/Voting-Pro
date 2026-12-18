import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

class PosterSignature extends CustomPainter {
  const PosterSignature(this.id, {this.thumbnail = false});
  final String id;
  final bool thumbnail;

  static const placements = <String, Rect>{
    'royal_a_vs_b_battle': Rect.fromLTWH(0.383, 0.025, 0.234, 0.16),
    'tagra_muqabla': Rect.fromLTWH(0.383, 0.025, 0.234, 0.16),
    'tagra_muqabla_blue_fire': Rect.fromLTWH(0.413, 0.266, 0.174, 0.16),
    'tagra_amethyst_inferno': Rect.fromLTWH(0.413, 0.266, 0.174, 0.16),
    'neon_purple_showdown': Rect.fromLTWH(0.413, 0.16, 0.174, 0.16),
    'metallic_vs_battle': Rect.fromLTWH(0.383, 0.012, 0.234, 0.16),
    'dart_royal_emerald_battle': Rect.fromLTWH(0.383, 0.018, 0.234, 0.16),
    'tagra_royal_thunder': Rect.fromLTWH(0.383, 0.085, 0.234, 0.16),
    'tagra_emerald_fire': Rect.fromLTWH(0.383, 0.063, 0.234, 0.16),
    'tagra_sapphire_crimson': Rect.fromLTWH(0.405, 0.04, 0.19, 0.16),
    'tagra_emerald_amber': Rect.fromLTWH(0.405, 0.04, 0.19, 0.16),
    'king_number_one': Rect.fromLTWH(0.405, 0.042, 0.19, 0.16),
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    var art = Offset.zero & size;
    if (thumbnail &&
        (id == 'neon_purple_showdown' || id == 'metallic_vs_battle')) {
      art = Alignment.center.inscribe(
          applyBoxFit(BoxFit.contain, const Size(4, 3), size).destination, art);
    }
    final slot = placements[id] ?? const Rect.fromLTWH(.377, .042, .246, .18);
    final scale = (slot.width * art.width / 240)
        .clamp(0.0, slot.height * art.height / 132).toDouble();
    if (scale <= 0) return;
    canvas.save();
    canvas.translate(art.center.dx, art.top + slot.top * art.height);
    canvas.scale(scale);
    final shape = Path()
      ..moveTo(-88, 5)
      ..quadraticBezierTo(0, -2, 88, 5)
      ..lineTo(99, 36)..lineTo(118, 43)..lineTo(108, 87)
      ..lineTo(91, 93)..lineTo(80, 119)
      ..lineTo(0, 129)..lineTo(-80, 119)..lineTo(-91, 93)
      ..lineTo(-108, 87)..lineTo(-118, 43)..lineTo(-99, 36)..close();
    const bounds = Rect.fromLTWH(-120, 0, 240, 132);
    canvas.drawShadow(shape, Colors.black, 4, false);
    canvas.drawPath(shape, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xff253556), Color(0xff050b21), Color(0xff28112a)],
    ).createShader(bounds));
    canvas.drawPath(shape, Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 3
      ..shader = const LinearGradient(colors: [
        Color(0xffbe7819), Color(0xffffef99), Color(0xffefa526),
        Color(0xffffef99), Color(0xffbe7819),
      ]).createShader(bounds));

    void line(String value, double y, double width, {bool brand = false}) {
      final label = TextPainter(
        textDirection: brand ? TextDirection.ltr : TextDirection.rtl,
        text: TextSpan(text: value, style: TextStyle(
          fontFamily: brand ? 'RobotoLocal' : 'NotoNaskhArabic',
          fontWeight: FontWeight.w900,
          fontStyle: brand ? FontStyle.italic : FontStyle.normal,
          fontSize: 40,
          color: brand ? const Color(0xffffdb55) : const Color(0xfffff8e5),
          shadows: const [Shadow(offset: Offset(0, 2), blurRadius: 2)],
        )),
      )..layout();
      final factor = (width / label.width).clamp(0.0, 1.05).toDouble();
      canvas.save();
      canvas.translate(0, y);
      canvas.scale(factor);
      label.paint(canvas, Offset(-label.width / 2, -label.height / 2));
      canvas.restore();
      label.dispose();
    }

    line('یہ پوسٹر', 23, 150);
    line(kIsWeb ? 'Voting Pro Web' : 'Voting Pro App', 65, 206, brand: true);
    line('سے بنایا گیا ہے', 101, 158);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PosterSignature oldDelegate) =>
      oldDelegate.id != id || oldDelegate.thumbnail != thumbnail;
}
