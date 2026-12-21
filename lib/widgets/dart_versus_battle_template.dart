import 'dart:io';
import 'template_photo_viewport.dart';
import 'package:flutter/material.dart';

/// Fully procedural 4:3 A-vs-B template. No raster artwork/assets are used.
class DartVersusBattleTemplate extends StatefulWidget {
  const DartVersusBattleTemplate({
    super.key,
    this.photoA,
    this.photoB,
    required this.nameA,
    required this.nameB,
    required this.onPickPhoto,
    required this.onEditName,
    this.preview = false,
    this.isExporting = false,
    this.initialScaleA = 1,
    this.initialScaleB = 1,
    this.initialOffsetA = Offset.zero,
    this.initialOffsetB = Offset.zero,
    this.onPhotoTransform,
    this.onPhotoSelected,
    this.selectedSideA,
    this.photoBackgroundBuilder,
    this.photoImageBuilder,
  });

  final File? photoA, photoB;
  final String nameA, nameB;
  final ValueChanged<bool> onPickPhoto, onEditName;
  final bool preview, isExporting;
  final double initialScaleA, initialScaleB;
  final Offset initialOffsetA, initialOffsetB;
  final void Function(bool, double, Offset)? onPhotoTransform;
  final ValueChanged<bool>? onPhotoSelected;
  final bool? selectedSideA;
  final PhotoViewportImageBuilder? Function(bool)? photoImageBuilder;
  final Widget Function(bool)? photoBackgroundBuilder;

  @override
  State<DartVersusBattleTemplate> createState() => _DartVersusBattleTemplateState();
}

class _DartVersusBattleTemplateState extends State<DartVersusBattleTemplate> {
  late double scaleA, scaleB;
  late Offset offsetA, offsetB;

  @override
  void initState() {
    super.initState();
    scaleA = widget.initialScaleA;
    scaleB = widget.initialScaleB;
    offsetA = widget.initialOffsetA;
    offsetB = widget.initialOffsetB;
  }

  @override
  void didUpdateWidget(covariant DartVersusBattleTemplate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialScaleA != widget.initialScaleA) scaleA = widget.initialScaleA;
    if (oldWidget.initialScaleB != widget.initialScaleB) scaleB = widget.initialScaleB;
    if (oldWidget.initialOffsetA != widget.initialOffsetA) offsetA = widget.initialOffsetA;
    if (oldWidget.initialOffsetB != widget.initialOffsetB) offsetB = widget.initialOffsetB;
  }

  void notify(bool sideA) => widget.onPhotoTransform?.call(
    sideA, sideA ? scaleA : scaleB, sideA ? offsetA : offsetB);

  Widget photo(bool sideA) {
    final file = widget.preview ? null : (sideA ? widget.photoA : widget.photoB);
    return TemplatePhotoViewport(
      faceCenteringSide: sideA,
      borderRadius: BorderRadius.circular(74),
      // Clear of the central shield and corner badges.
      photoInsets: sideA
          ? const EdgeInsets.fromLTRB(25, 55, 120, 20)
          : const EdgeInsets.fromLTRB(120, 55, 25, 20),
      file: file,
      imageBuilder: widget.photoImageBuilder?.call(sideA),
      background: widget.photoBackgroundBuilder?.call(sideA) ??
          const ColoredBox(color: Colors.black),
      scale: sideA ? scaleA : scaleB,
      offset: sideA ? offsetA : offsetB,
      minScale: 0.5,
      maxScale: 7,
      interactive: !widget.preview && !widget.isExporting,
      selected: widget.selectedSideA == sideA,
      onPick: () => widget.onPickPhoto(sideA),
      onSelected: widget.preview || widget.isExporting
          ? null
          : () => widget.onPhotoSelected?.call(sideA),
      onTransform: widget.preview || widget.isExporting
          ? null
          : (nextScale, nextOffset) {
              setState(() {
                if (sideA) {
                  scaleA = nextScale;
                  offsetA = nextOffset;
                } else {
                  scaleB = nextScale;
                  offsetB = nextOffset;
                }
              });
              notify(sideA);
            },
      placeholder: !widget.preview && !widget.isExporting
          ? const Center(
              child: Icon(Icons.add_photo_alternate_outlined,
                  color: Colors.white70, size: 68),
            )
          : const SizedBox.expand(),
    );
  }

  Widget name(bool sideA) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.preview || widget.isExporting ? null : () => widget.onEditName(sideA),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(sideA ? widget.nameA : widget.nameB,
            maxLines: 1, textDirection: RegExp(r'[\u0600-\u06FF]').hasMatch(sideA ? widget.nameA : widget.nameB)
                ? TextDirection.rtl : TextDirection.ltr,
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: 'NotoNastaliqUrdu',
              fontSize: 64, fontWeight: FontWeight.w900,
              color: Color(0xffffe9a0),
              shadows: [Shadow(color: Colors.black, blurRadius: 5,
                offset: Offset(2, 3)), Shadow(color: Color(0xffffbd38), blurRadius: 9)])),
        ),
      ),
    ),
  );

  Widget _frameArtwork({bool foreground = false}) {
    final artwork = CustomPaint(
      isComplex: !widget.preview,
      painter: _DartVersusFramePainter(
        backgroundOnly: !foreground,
        foregroundOnly: foreground,
      ),
    );
    // Gallery tiles already have their own repaint boundaries.
    return widget.preview ? artwork : RepaintBoundary(child: artwork);
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff080713),
    child: Center(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 1448, height: 1086,
          child: Stack(fit: StackFit.expand, children: [
            _frameArtwork(),
            Positioned(left: 88, top: 148, width: 545, height: 586, child: photo(true)),
            Positioned(left: 815, top: 148, width: 545, height: 586, child: photo(false)),
            IgnorePointer(child: _frameArtwork(foreground: true)),
            if (!widget.preview) ...[
              Positioned(left: 75, top: 842, width: 555, height: 120, child: name(true)),
              Positioned(left: 818, top: 842, width: 555, height: 120, child: name(false)),
            ],
          ]),
        ),
      ),
    ),
  );
}

class _DartVersusFramePainter extends CustomPainter {
  const _DartVersusFramePainter({this.backgroundOnly = false, this.foregroundOnly = false});
  final bool backgroundOnly;
  final bool foregroundOnly;

  static const _panelA = Rect.fromLTWH(68, 112, 584, 640);
  static const _panelB = Rect.fromLTWH(796, 112, 584, 640);
  static const _purpleGlow = Color(0xffd44cff);
  static const _greenGlow = Color(0xff71ff43);

  @override
  void paint(Canvas canvas, Size size) {
    const w = 1448.0, h = 1086.0;
    canvas.save();
    canvas.scale(size.width / w, size.height / h);
    final bounds = const Rect.fromLTWH(0, 0, w, h);

    if (!foregroundOnly) {
    canvas.drawRect(bounds, Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xff16002c), Color(0xff3b0872), Color(0xff090b18),
        Color(0xff07551c), Color(0xff001d0a)],
      stops: [0, .30, .5, .72, 1],
    ).createShader(bounds));

    // Radiant energy streaks, purple on A and emerald on B.
    for (int i = 0; i < 25; i++) {
      final x = i * 60.0;
      final left = i < 12;
      final p = Paint()
        ..color = (left ? const Color(0xffd34cff) : const Color(0xff67ff45)).withOpacity(.24)
        ..strokeWidth = i % 3 == 0 ? 5 : 2
        ..style = PaintingStyle.stroke;
      final path = Path()..moveTo(x, 0)
        ..cubicTo(x + (left ? -90 : 90), 250, 720 + (x - 720) * .2, 700, 720, 1086);
      canvas.drawPath(path, p);
    }
    final floor = Paint()..shader = const RadialGradient(
      colors: [Color(0x99ffffff), Color(0x4437ffbb), Color(0x00000000)],
    ).createShader(const Rect.fromLTWH(300, 850, 850, 230));
    canvas.drawOval(const Rect.fromLTWH(250, 900, 950, 170), floor);

    _dragon(canvas, const Offset(300, 85), const Color(0xffc44cff), false);
    _dragon(canvas, const Offset(1145, 85), const Color(0xff70ff43), true);
    // The glow belongs behind the photos, where it cannot tint them.
    _panelGlow(canvas, _panelA, _purpleGlow);
    _panelGlow(canvas, _panelB, _greenGlow);
    }

    if (!backgroundOnly) {
    _panel(canvas, _panelA, _purpleGlow);
    _panel(canvas, _panelB, _greenGlow);

    _crown(canvas, const Offset(152, 65), 1.05);
    _crown(canvas, const Offset(1296, 65), 1.05);
    _badge(canvas, const Offset(125, 112), 'A', const Color(0xff7c22db));
    _badge(canvas, const Offset(1323, 112), 'B', const Color(0xff167c24));
    _gem(canvas, const Offset(70, 435), 31, const Color(0xffd75aff));
    _gem(canvas, const Offset(1378, 435), 31, const Color(0xff70ff51));

    // Central crowned shield and laurels.
    _laurel(canvas, const Offset(724, 390));
    final shield = Path()..moveTo(585, 180)..lineTo(724, 130)..lineTo(863, 180)
      ..lineTo(850, 520)..quadraticBezierTo(824, 610, 724, 665)
      ..quadraticBezierTo(624, 610, 598, 520)..close();
    _metal(canvas, shield, 12);
    final inner = Path()..moveTo(610, 192)..lineTo(724, 153)..lineTo(838, 192)
      ..lineTo(827, 505)..quadraticBezierTo(805, 570, 724, 620)
      ..quadraticBezierTo(643, 570, 621, 505)..close();
    canvas.drawPath(inner, Paint()..shader = const LinearGradient(
      colors: [Color(0xff57008d), Color(0xff17002b), Color(0xff315b16)],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    ).createShader(const Rect.fromLTWH(610, 153, 228, 467)));
    _crown(canvas, const Offset(724, 155), 1.45);
    _text(canvas, 'تگڑا', const Offset(724, 330), 88, const Color(0xffffd33d));
    _text(canvas, 'مقابلہ', const Offset(724, 425), 77, const Color(0xfffaf7ff));

    final vs = Path()..moveTo(610, 615)..lineTo(724, 575)..lineTo(838, 615)
      ..lineTo(820, 835)..lineTo(724, 900)..lineTo(628, 835)..close();
    _metal(canvas, vs, 11);
    canvas.drawPath(vs, Paint()..shader = const LinearGradient(
      colors: [Color(0xff6900a7), Color(0xff120022), Color(0xff176b21)],
    ).createShader(const Rect.fromLTWH(610, 575, 228, 325)));
    _text(canvas, 'VS', const Offset(724, 730), 118, const Color(0xffffd34b));
    _gem(canvas, const Offset(724, 610), 32, const Color(0xffd65cff));

    _namePlate(canvas, const Rect.fromLTWH(50, 818, 590, 180), const Color(0xff52008a));
    _namePlate(canvas, const Rect.fromLTWH(808, 818, 590, 180), const Color(0xff07531b));

    for (final point in [const Offset(35, 780), const Offset(1410, 780),
      const Offset(724, 1030), const Offset(724, 40)]) {
      _spark(canvas, point, 19);
    }
    }
    canvas.restore();
  }

  void _panelGlow(Canvas canvas, Rect rect, Color color) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(78)),
      Paint()
        ..color = color.withOpacity(.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
    );
  }

  void _panel(Canvas c, Rect r, Color glow) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(78));
    c.drawRRect(rr, Paint()..color = const Color(0xff07070d)
      ..style = PaintingStyle.stroke..strokeWidth = 25);
    c.drawRRect(rr, Paint()..shader = const LinearGradient(
      colors: [Color(0xffffffff), Color(0xffffd36a), Color(0xff98601b),
        Color(0xfffff0a0), Color(0xffa86b18)],
    ).createShader(r)..style = PaintingStyle.stroke..strokeWidth = 15);
    c.drawRRect(RRect.fromRectAndRadius(r.deflate(19), const Radius.circular(60)),
      Paint()..color = const Color(0xffffdf82)..style = PaintingStyle.stroke..strokeWidth = 4);
    _gem(c, Offset(r.center.dx, r.bottom - 3), 34, glow);
  }

  void _namePlate(Canvas c, Rect r, Color fill) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(48));
    c.drawRRect(rr, Paint()..color = const Color(0xffffc84e)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
    c.drawRRect(rr, Paint()..shader = const LinearGradient(
      colors: [Color(0xfffff4b5), Color(0xffb36c13), Color(0xffffd65b)],
    ).createShader(r));
    c.drawRRect(RRect.fromRectAndRadius(r.deflate(14), const Radius.circular(35)),
      Paint()..color = fill);
    c.drawRRect(RRect.fromRectAndRadius(r.deflate(14), const Radius.circular(35)),
      Paint()..color = const Color(0xffffe48c)..style = PaintingStyle.stroke..strokeWidth = 4);
    _gem(c, Offset(r.left + 12, r.center.dy), 28, const Color(0xffd65cff));
    _gem(c, Offset(r.right - 12, r.center.dy), 28, const Color(0xffd65cff));
  }

  void _metal(Canvas c, Path path, double width) {
    c.drawPath(path, Paint()..color = const Color(0xff080811)
      ..style = PaintingStyle.stroke..strokeWidth = width + 15..strokeJoin = StrokeJoin.round);
    c.drawPath(path, Paint()..shader = const LinearGradient(
      colors: [Color(0xffffffff), Color(0xffffd66c), Color(0xff9b5d12),
        Color(0xfffff4b0), Color(0xffb47a20)],
    ).createShader(const Rect.fromLTWH(560, 100, 330, 850))
      ..style = PaintingStyle.stroke..strokeWidth = width..strokeJoin = StrokeJoin.round);
  }

  void _badge(Canvas c, Offset center, String label, Color color) {
    final r = Rect.fromCenter(center: center, width: 112, height: 125);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(28)),
      Paint()..color = const Color(0xffffd75c));
    c.drawRRect(RRect.fromRectAndRadius(r.deflate(9), const Radius.circular(22)),
      Paint()..color = color);
    _text(c, label, center.translate(0, 2), 91, const Color(0xffffe28a));
  }

  void _crown(Canvas c, Offset center, double scale) {
    c.save(); c.translate(center.dx, center.dy); c.scale(scale);
    final p = Path()..moveTo(-42, 25)..lineTo(-36, -15)..lineTo(-15, 5)
      ..lineTo(0, -42)..lineTo(16, 5)..lineTo(38, -17)..lineTo(43, 25)..close();
    c.drawPath(p, Paint()..shader = const LinearGradient(
      colors: [Color(0xfffff4a6), Color(0xffffbc19), Color(0xffa95a08)],
    ).createShader(const Rect.fromLTWH(-44, -42, 88, 70)));
    c.drawRect(const Rect.fromLTRB(-42, 24, 42, 36), Paint()..color = const Color(0xffffd451));
    for (final x in [-36.0, -15.0, 0.0, 16.0, 38.0]) {
      c.drawCircle(Offset(x, x == 0 ? -42 : (x.abs() > 30 ? -15 : 5)), 5,
        Paint()..color = Colors.white);
    }
    c.restore();
  }

  void _gem(Canvas c, Offset center, double r, Color color) {
    final p = Path()..moveTo(center.dx, center.dy-r)
      ..lineTo(center.dx+r*.75, center.dy-r*.25)
      ..lineTo(center.dx+r*.65, center.dy+r*.58)
      ..lineTo(center.dx, center.dy+r)
      ..lineTo(center.dx-r*.65, center.dy+r*.58)
      ..lineTo(center.dx-r*.75, center.dy-r*.25)..close();
    c.drawPath(p, Paint()..color = const Color(0xffffd15b));
    c.drawPath(p, Paint()..shader = LinearGradient(
      colors: [color, const Color(0xff18002d), color],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    ).createShader(Rect.fromCircle(center: center, radius: r)));
    c.drawLine(Offset(center.dx, center.dy-r+5), Offset(center.dx, center.dy+r-5),
      Paint()..color = Colors.white.withOpacity(.8)..strokeWidth = 3);
  }

  void _laurel(Canvas c, Offset center) {
    for (int i=0; i<9; i++) {
      final y = -80.0 + i*19;
      for (final side in [-1.0, 1.0]) {
        c.save(); c.translate(center.dx + side*(90+i*4), center.dy+y);
        c.rotate(side * -.55);
        c.drawOval(const Rect.fromLTWH(-9, -18, 18, 36),
          Paint()..color = const Color(0xffffd451));
        c.restore();
      }
    }
  }

  void _dragon(Canvas c, Offset center, Color color, bool flip) {
    c.save(); c.translate(center.dx, center.dy); if (flip) c.scale(-1, 1);
    final p = Path()..moveTo(-180, 28)..quadraticBezierTo(-115, -70, -50, -32)
      ..lineTo(-15, -100)..lineTo(15, -35)..lineTo(68, -76)
      ..lineTo(54, -18)..quadraticBezierTo(135, -20, 185, 55)
      ..quadraticBezierTo(85, 32, 30, 92)..quadraticBezierTo(-55, 54, -180, 28)..close();
    c.drawPath(p, Paint()..color = color.withOpacity(.38)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
    c.drawPath(p, Paint()..color = color.withOpacity(.42));
    c.drawCircle(const Offset(60, -22), 6, Paint()..color = const Color(0xffffee69));
    c.restore();
  }

  void _spark(Canvas c, Offset p, double r) {
    final path = Path()..moveTo(p.dx, p.dy-r)..lineTo(p.dx+r*.22, p.dy-r*.22)
      ..lineTo(p.dx+r, p.dy)..lineTo(p.dx+r*.22, p.dy+r*.22)
      ..lineTo(p.dx, p.dy+r)..lineTo(p.dx-r*.22, p.dy+r*.22)
      ..lineTo(p.dx-r, p.dy)..lineTo(p.dx-r*.22, p.dy-r*.22)..close();
    c.drawPath(path, Paint()..color = const Color(0xffffe88a));
  }

  void _text(Canvas c, String value, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(text: value, style: TextStyle(
        fontSize: size, fontWeight: FontWeight.w900, color: color,
        shadows: const [Shadow(color: Colors.black, blurRadius: 8, offset: Offset(3, 4))],
      )),
      textDirection: TextDirection.rtl, textAlign: TextAlign.center,
    );
    try {
      tp.layout();
      tp.paint(c, Offset(center.dx-tp.width/2, center.dy-tp.height/2));
    } finally {
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(covariant _DartVersusFramePainter oldDelegate) => false;
}
