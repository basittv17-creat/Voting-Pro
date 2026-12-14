import 'package:flutter/material.dart';

/// Decorative spaces in normalized poster coordinates. Frame presets use
/// the editor's existing seven logical pixels of padding above the photos.
class PosterSignature extends CustomPainter {
  const PosterSignature(this.id, {this.thumbnail = false});
  final String id;
  final bool thumbnail;

  static const placements = <String, Rect>{
    'royal_a_vs_b_battle': Rect.fromLTWH(.14, .954, .18, .044),
    'tagra_muqabla': Rect.fromLTWH(.62, .953, .18, .045),
    'tagra_muqabla_blue_fire': Rect.fromLTWH(.454, .266, .092, .11),
    'tagra_amethyst_inferno': Rect.fromLTWH(.454, .266, .092, .11),
    'neon_purple_showdown': Rect.fromLTWH(.45, .16, .10, .122),
    'metallic_vs_battle': Rect.fromLTWH(.108, .012, .18, .05),
    'dart_royal_emerald_battle': Rect.fromLTWH(.26, .018, .18, .06),
    'tagra_royal_thunder': Rect.fromLTWH(.04, .085, .185, .072),
    'tagra_emerald_fire': Rect.fromLTWH(.055, .063, .192, .062),
    'tagra_sapphire_crimson': Rect.fromLTWH(.408, .04, .184, .065),
    'tagra_emerald_amber': Rect.fromLTWH(.408, .04, .184, .065),
    'king_number_one': Rect.fromLTWH(.411, .042, .178, .06),
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final slot = placements[id];
    var art = Offset.zero & size;
    if (thumbnail &&
        (id == 'neon_purple_showdown' || id == 'metallic_vs_battle')) {
      art = Alignment.center.inscribe(
          applyBoxFit(BoxFit.contain, const Size(4, 3), size).destination, art);
    }
    final box = slot == null
        ? Rect.fromCenter(
            center: Offset(size.width / 2, thumbnail ? size.height * .048 : 6),
            width: size.width * .21,
            height: thumbnail ? size.height * .08 : 10)
        : Rect.fromLTWH(
            art.left + slot.left * art.width,
            art.top + slot.top * art.height,
            slot.width * art.width,
            slot.height * art.height);
    final stacked = slot != null && slot.height > .1;
    final label = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      text: TextSpan(
          text: stacked ? 'Voting\nPro' : 'Voting Pro',
          style: const TextStyle(
            fontFamily: 'RobotoLocal',
            fontSize: 40,
            height: 1.12,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w500,
            color: Color(0xfffff3d4),
            shadows: [
              Shadow(color: Colors.black, blurRadius: 5, offset: Offset(0, 2))
            ],
          )),
    )..layout();
    final scale =
        applyBoxFit(BoxFit.contain, label.size, box.size).destination.width /
            label.width;
    canvas.save();
    canvas.translate(box.center.dx, box.center.dy);
    canvas.scale(scale);
    final origin = Offset(-label.width / 2, -label.height / 2);
    if (slot == null || slot.top > .9 || id == 'metallic_vs_battle') {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              (origin & label.size).inflate(2), const Radius.circular(7)),
          Paint()..color = const Color(0xdd101421));
    }
    label.paint(canvas, origin);
    canvas.restore();
    label.dispose();
  }

  @override
  bool shouldRepaint(PosterSignature oldDelegate) =>
      oldDelegate.id != id || oldDelegate.thumbnail != thumbnail;
}
