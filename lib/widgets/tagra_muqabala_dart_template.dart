import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'template_photo_viewport.dart';

/// Visual palettes for the procedural Tagra Muqabala canvas.
enum TagraMuqabalaStyle {
  blueFire,
  amethystInferno,
  sapphireCrimson(centerCrests: true),
  emeraldAmber(centerCrests: true);

  const TagraMuqabalaStyle({bool centerCrests = false})
      : _centerCrests = centerCrests;

  final bool _centerCrests;

  static TagraMuqabalaStyle? fromTemplateId(String? id) => switch (id) {
        'tagra_muqabla_blue_fire' => blueFire,
        'tagra_amethyst_inferno' => amethystInferno,
        'tagra_sapphire_crimson' => sapphireCrimson,
        'tagra_emerald_amber' => emeraldAmber,
        _ => null,
      };
}

/// A fully procedural Tagra Muqabala template.
///
/// All decorative artwork is drawn with Flutter Canvas APIs. No PNG or other
/// raster artwork is used for the template itself.
class TagraMuqabalaDartTemplate extends StatefulWidget {
  const TagraMuqabalaDartTemplate({
    super.key,
    this.photoA,
    this.photoB,
    required this.nameA,
    required this.nameB,
    required this.onPickPhoto,
    required this.onEditName,
    this.preview = false,
    this.style = TagraMuqabalaStyle.blueFire,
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

  final File? photoA;
  final File? photoB;
  final String nameA;
  final String nameB;
  final ValueChanged<bool> onPickPhoto;
  final ValueChanged<bool> onEditName;
  final bool preview;
  final TagraMuqabalaStyle style;
  final bool isExporting;
  final double initialScaleA;
  final double initialScaleB;
  final Offset initialOffsetA;
  final Offset initialOffsetB;
  final void Function(bool sideA, double scale, Offset offset)?
      onPhotoTransform;
  final ValueChanged<bool>? onPhotoSelected;
  final bool? selectedSideA;
  final PhotoViewportImageBuilder? Function(bool)? photoImageBuilder;
  final Widget Function(bool sideA)? photoBackgroundBuilder;

  @override
  State<TagraMuqabalaDartTemplate> createState() =>
      _TagraMuqabalaDartTemplateState();
}

class _TagraMuqabalaDartTemplateState
    extends State<TagraMuqabalaDartTemplate> {
  late double _scaleA;
  late double _scaleB;
  late Offset _offsetA;
  late Offset _offsetB;

  @override
  void initState() {
    super.initState();
    _scaleA = widget.initialScaleA;
    _scaleB = widget.initialScaleB;
    _offsetA = widget.initialOffsetA;
    _offsetB = widget.initialOffsetB;
  }

  @override
  void didUpdateWidget(covariant TagraMuqabalaDartTemplate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialScaleA != widget.initialScaleA) {
      _scaleA = widget.initialScaleA;
    }
    if (oldWidget.initialScaleB != widget.initialScaleB) {
      _scaleB = widget.initialScaleB;
    }
    if (oldWidget.initialOffsetA != widget.initialOffsetA) {
      _offsetA = widget.initialOffsetA;
    }
    if (oldWidget.initialOffsetB != widget.initialOffsetB) {
      _offsetB = widget.initialOffsetB;
    }
  }

  void _notifyPhotoTransform(bool sideA) {
    widget.onPhotoTransform?.call(
      sideA,
      sideA ? _scaleA : _scaleB,
      sideA ? _offsetA : _offsetB,
    );
  }

  Widget _photo(bool sideA) {
    final file = widget.preview ? null : (sideA ? widget.photoA : widget.photoB);
    return TemplatePhotoViewport(
      faceCenteringSide: sideA,
      key: ValueKey('tagra-photo-' + (sideA ? 'A' : 'B')),
      file: file,
      imageBuilder: widget.photoImageBuilder?.call(sideA),
      borderRadius: BorderRadius.circular(18),
      // Clear of the crests and central VS emblem.
      photoInsets: widget.style._centerCrests
          ? const EdgeInsets.fromLTRB(14, 78, 14, 16)
          : sideA
              ? const EdgeInsets.fromLTRB(12, 125, 90, 15)
              : const EdgeInsets.fromLTRB(90, 125, 12, 15),
      background: widget.photoBackgroundBuilder?.call(sideA) ??
          const ColoredBox(color: Color(0xff171c27)),
      scale: sideA ? _scaleA : _scaleB,
      offset: sideA ? _offsetA : _offsetB,
      minScale: 0.5,
      maxScale: 7,
      semanticLabel: 'Photo ' + (sideA ? 'A' : 'B'),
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
                  _scaleA = nextScale;
                  _offsetA = nextOffset;
                } else {
                  _scaleB = nextScale;
                  _offsetB = nextOffset;
                }
              });
              _notifyPhotoTransform(sideA);
            },
      placeholder: !widget.preview && !widget.isExporting
          ? const Center(
              child: Icon(
                Icons.add_photo_alternate_outlined,
                color: Colors.white70,
                size: 68,
              ),
            )
          : const SizedBox.expand(),
    );
  }

  Widget _name(bool sideA) {
    final raw = (sideA ? widget.nameA : widget.nameB).trim();
    final value = raw.isEmpty
        ? (sideA ? 'A SIDE NAME' : 'B SIDE NAME')
        : raw;
    final isUrdu = RegExp(r'[\u0600-\u06FF]').hasMatch(value);
    return GestureDetector(
      key: ValueKey('tagra-name-' + (sideA ? 'A' : 'B')),
      behavior: HitTestBehavior.opaque,
      onTap: widget.preview || widget.isExporting
          ? null
          : () => widget.onEditName(sideA),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: widget.style._centerCrests && isUrdu
                    ? 'NotoNaskhArabic'
                    : 'RobotoLocal',
                fontFamilyFallback: const ['NotoNastaliqUrdu', 'Roboto'],
                fontSize: 58,
                fontWeight: FontWeight.w900,
                letterSpacing: widget.style._centerCrests && isUrdu ? 0 : 1.5,
                color: widget.style._centerCrests
                    ? const Color(0xffffe69d)
                    : const Color(0xfff7f8ff),
                shadows: const [
                  Shadow(
                    color: Colors.black,
                    blurRadius: 7,
                    offset: Offset(3, 4),
                  ),
                  Shadow(color: Color(0xffffc447), blurRadius: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _frameArtwork({bool foreground = false}) {
    final artwork = CustomPaint(
      isComplex: !widget.preview,
      painter: _TagraMuqabalaPainter(
        style: widget.style,
        backgroundOnly: !foreground,
        foregroundOnly: foreground,
      ),
    );
    // Gallery tiles already have their own repaint boundaries.
    return widget.preview ? artwork : RepaintBoundary(child: artwork);
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xff080d17),
        child: Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 1448,
              height: 1086,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _frameArtwork(),
                  Positioned(
                    left: 80,
                    top: 160,
                    width: 540,
                    height: 760,
                    child: _photo(true),
                  ),
                  Positioned(
                    left: 828,
                    top: 160,
                    width: 540,
                    height: 760,
                    child: _photo(false),
                  ),
                  IgnorePointer(child: _frameArtwork(foreground: true)),
                  Positioned(
                    left: 54,
                    top: 945,
                    width: 620,
                    height: 92,
                    child: _name(true),
                  ),
                  Positioned(
                    left: 774,
                    top: 945,
                    width: 620,
                    height: 92,
                    child: _name(false),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _TagraMuqabalaPainter extends CustomPainter {
  const _TagraMuqabalaPainter({
    this.style = TagraMuqabalaStyle.blueFire,
    this.backgroundOnly = false,
    this.foregroundOnly = false,
  });

  final TagraMuqabalaStyle style;
  final bool backgroundOnly;
  final bool foregroundOnly;

  static const double _width = 1448;
  static const double _height = 1086;
  static const _photoFrameA = Rect.fromLTWH(56, 142, 580, 802);
  static const _photoFrameB = Rect.fromLTWH(812, 142, 580, 802);

  Color get _blue => switch (style) {
        TagraMuqabalaStyle.blueFire => const Color(0xff00bfff),
        TagraMuqabalaStyle.amethystInferno => const Color(0xffb66cff),
        TagraMuqabalaStyle.sapphireCrimson => const Color(0xff458bff),
        TagraMuqabalaStyle.emeraldAmber => const Color(0xff38e5a2),
      };
  Color get _blueDeep => switch (style) {
        TagraMuqabalaStyle.blueFire => const Color(0xff07518b),
        TagraMuqabalaStyle.amethystInferno => const Color(0xff51216f),
        TagraMuqabalaStyle.sapphireCrimson => const Color(0xff123994),
        TagraMuqabalaStyle.emeraldAmber => const Color(0xff075947),
      };
  Color get _red => switch (style) {
        TagraMuqabalaStyle.blueFire => const Color(0xffff4b16),
        TagraMuqabalaStyle.amethystInferno => const Color(0xffff713d),
        TagraMuqabalaStyle.sapphireCrimson => const Color(0xffff3657),
        TagraMuqabalaStyle.emeraldAmber => const Color(0xffffba47),
      };
  Color get _redDeep => switch (style) {
        TagraMuqabalaStyle.blueFire => const Color(0xff8f160e),
        TagraMuqabalaStyle.amethystInferno => const Color(0xff8d2d1d),
        TagraMuqabalaStyle.sapphireCrimson => const Color(0xff840c33),
        TagraMuqabalaStyle.emeraldAmber => const Color(0xff843c0b),
      };
  Color get _gold => switch (style) {
        TagraMuqabalaStyle.amethystInferno => const Color(0xffffdfa0),
        TagraMuqabalaStyle.sapphireCrimson => const Color(0xffffdc74),
        TagraMuqabalaStyle.emeraldAmber => const Color(0xffffe6aa),
        TagraMuqabalaStyle.blueFire => const Color(0xffffcf55),
      };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _width, size.height / _height);
    final bounds = const Rect.fromLTWH(0, 0, _width, _height);

    if (!foregroundOnly) {
      _paintArenaBackground(canvas, bounds);
      _paintPhotoPanelFills(canvas);
      if (style == TagraMuqabalaStyle.amethystInferno) {
        _paintAmethystInfernoMotif(canvas);
      }
      _drawPhotoFrameGlow(canvas, _photoFrameA, _blue);
      _drawPhotoFrameGlow(canvas, _photoFrameB, _red);
    }
    if (!backgroundOnly) {
      _paintPhotoFrames(canvas);
      _paintSideCrests(canvas);
      if (style._centerCrests) {
        _paintRoyalCrests(canvas);
      } else {
        _paintTitleBadge(canvas);
        _paintVersusEmblem(canvas);
      }
      _paintNamePlates(canvas);
      _paintOuterFrame(canvas);
      _paintCornerAccents(canvas);
    }
    canvas.restore();
  }

  void _paintArenaBackground(Canvas canvas, Rect bounds) {
    final backgroundColors = style._centerCrests
        ? [
            const Color(0xff080b17),
            _blueDeep,
            const Color(0xff0c101c),
            _redDeep,
            const Color(0xff180810),
          ]
        : style == TagraMuqabalaStyle.amethystInferno
        ? const [
            Color(0xff180d2b),
            Color(0xff32134b),
            Color(0xff11121d),
            Color(0xff4a1b16),
            Color(0xff1b090e),
          ]
        : const [
            Color(0xff03172b),
            Color(0xff06365a),
            Color(0xff101a29),
            Color(0xff42160f),
            Color(0xff170909),
          ];
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: backgroundColors,
          stops: const [0, .27, .5, .75, 1],
        ).createShader(bounds),
    );

    final usePaletteGlow =
        style._centerCrests || style == TagraMuqabalaStyle.amethystInferno;
    final leftGlowColors = usePaletteGlow
        ? [
            _blue.withOpacity(.60),
            _blue.withOpacity(.22),
            Colors.transparent,
          ]
        : const [
            Color(0x9950dfff),
            Color(0x44319bff),
            Color(0x00001938),
          ];
    final rightGlowColors = usePaletteGlow
        ? [
            _red.withOpacity(.60),
            _red.withOpacity(.22),
            Colors.transparent,
          ]
        : const [
            Color(0x99ff6a26),
            Color(0x44e92a12),
            Color(0x000d0000),
          ];
    final leftGlow = Paint()
      ..shader = RadialGradient(
        colors: leftGlowColors,
      ).createShader(const Rect.fromLTWH(-120, 120, 790, 880));
    final rightGlow = Paint()
      ..shader = RadialGradient(
        colors: rightGlowColors,
      ).createShader(const Rect.fromLTWH(780, 100, 790, 900));
    canvas.drawRect(bounds, leftGlow);
    canvas.drawRect(bounds, rightGlow);

    for (var i = 0; i < 19; i++) {
      final y = 25.0 + i * 57;
      final x = 12.0 + (i % 4) * 38;
      _drawEnergyArc(
        canvas,
        Offset(x, y),
        Offset(250 + (i % 5) * 48, y + 95 + (i % 3) * 22),
        Offset(410 + (i % 4) * 42, 460 + i * 18),
        _blue,
        1.5 + (i % 3),
      );
      _drawEnergyArc(
        canvas,
        Offset(_width - x, y + 15),
        Offset(_width - 250 - (i % 5) * 48, y + 105),
        Offset(_width - 410 - (i % 4) * 42, 460 + i * 18),
        _red,
        1.5 + (i % 3),
      );
    }

    final lightning = Path()
      ..moveTo(728, 0)
      ..lineTo(703, 92)
      ..lineTo(739, 164)
      ..lineTo(706, 246)
      ..lineTo(741, 330)
      ..lineTo(707, 423)
      ..lineTo(739, 510)
      ..lineTo(704, 610)
      ..lineTo(742, 700)
      ..lineTo(708, 796)
      ..lineTo(737, 891)
      ..lineTo(705, 986)
      ..lineTo(724, 1086);
    canvas.drawPath(
      lightning,
      Paint()
        ..color = _blue.withOpacity(.62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
    canvas.drawPath(
      lightning.shift(const Offset(7, 0)),
      Paint()
        ..color = _red.withOpacity(.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15),
    );
    canvas.drawPath(
      lightning,
      Paint()
        ..color = const Color(0xffffe6a2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );

    _paintStadiumLights(canvas, const Offset(112, 72), _blue);
    _paintStadiumLights(
      canvas,
      const Offset(1336, 72),
      usePaletteGlow ? _red : const Color(0xffffb24b),
    );
    _paintSparks(canvas);
  }


  void _paintAmethystInfernoMotif(Canvas canvas) {
    const center = Offset(724, 584);
    for (var i = 0; i < 24; i++) {
      final angle = (math.pi * 2 * i) / 24;
      final start = Offset(
        center.dx + math.cos(angle) * 174,
        center.dy + math.sin(angle) * 174,
      );
      final end = Offset(
        center.dx + math.cos(angle) * 246,
        center.dy + math.sin(angle) * 246,
      );
      final control = Offset(
        center.dx + math.cos(angle + .035) * 216,
        center.dy + math.sin(angle + .035) * 216,
      );
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
      canvas.drawPath(
        path,
        Paint()
          ..color = (i.isEven ? _blue : _red).withOpacity(.34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = i % 3 == 0 ? 6 : 3
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }

    for (var i = 0; i < 13; i++) {
      final x = 660.0 + i * 10.7;
      final y = i.isEven ? 360.0 : 379.0;
      final diamond = Path()
        ..moveTo(x, y - 8)
        ..lineTo(x + 6, y)
        ..lineTo(x, y + 8)
        ..lineTo(x - 6, y)
        ..close();
      canvas.drawPath(
        diamond,
        Paint()
          ..color = _gold.withOpacity(.52)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  void _drawEnergyArc(
    Canvas canvas,
    Offset start,
    Offset control,
    Offset end,
    Color color,
    double strokeWidth,
  ) {
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    final paint = Paint()
      ..color = color.withOpacity(.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawPath(path, paint);
  }

  void _paintStadiumLights(Canvas canvas, Offset center, Color glow) {
    canvas.drawCircle(
      center,
      66,
      Paint()
        ..color = glow.withOpacity(.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
    );
    for (var row = 0; row < 2; row++) {
      for (var column = 0; column < 4; column++) {
        final point = Offset(
          center.dx + (column - 1.5) * 31,
          center.dy + (row - .5) * 31,
        );
        canvas.drawCircle(
          point,
          8,
          Paint()
            ..color = const Color(0xfff8fbff)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        canvas.drawCircle(point, 5, Paint()..color = Colors.white);
      }
    }
  }

  void _paintSparks(Canvas canvas) {
    for (var i = 0; i < 54; i++) {
      final sideA = i.isEven;
      final x = sideA
          ? 18.0 + ((i * 73) % 500)
          : 930.0 + ((i * 67) % 500);
      final y = 24.0 + ((i * 97) % 1020);
      final radius = 1.5 + (i % 4);
      final color = sideA ? _blue : _red;
      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()
          ..color = color.withOpacity(.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
  }

  void _paintPhotoPanelFills(Canvas canvas) {
    _drawPanelFill(
      canvas,
      const Rect.fromLTWH(56, 142, 580, 802),
      style == TagraMuqabalaStyle.amethystInferno
          ? const Color(0xff241638)
          : const Color(0xff13202d),
    );
    _drawPanelFill(
      canvas,
      const Rect.fromLTWH(812, 142, 580, 802),
      style == TagraMuqabalaStyle.amethystInferno
          ? const Color(0xff351a1a)
          : const Color(0xff211a1b),
    );
  }

  Path _beveledRect(Rect rect, double cut) => Path()
    ..moveTo(rect.left + cut, rect.top)
    ..lineTo(rect.right - cut, rect.top)
    ..lineTo(rect.right, rect.top + cut)
    ..lineTo(rect.right, rect.bottom - cut)
    ..lineTo(rect.right - cut, rect.bottom)
    ..lineTo(rect.left + cut, rect.bottom)
    ..lineTo(rect.left, rect.bottom - cut)
    ..lineTo(rect.left, rect.top + cut)
    ..close();

  void _drawPanelFill(Canvas canvas, Rect rect, Color tint) {
    final path = _beveledRect(rect, 35);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tint, const Color(0xff111722), tint.withOpacity(.82)],
        ).createShader(rect),
    );
    canvas.drawPath(
      _beveledRect(rect.deflate(14), 25),
      Paint()
        ..color = Colors.white.withOpacity(.035)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _paintPhotoFrames(Canvas canvas) {
    _drawPhotoFrame(canvas, _photoFrameA, _blue);
    _drawPhotoFrame(canvas, _photoFrameB, _red);
  }

  void _drawPhotoFrameGlow(Canvas canvas, Rect rect, Color accent) {
    canvas.drawPath(
      _beveledRect(rect, 37),
      Paint()
        ..color = accent.withOpacity(.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 29
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
    );
  }

  void _drawPhotoFrame(Canvas canvas, Rect rect, Color accent) {
    final path = _beveledRect(rect, 37);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xff070a12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 25
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xfffff5c6),
            Color(0xffb77a26),
            Color(0xffffe9a1),
            Color(0xff9b5c18),
            Color(0xffffdf7d),
          ],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = accent.withOpacity(.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawPath(
      _beveledRect(rect.deflate(20), 24),
      Paint()
        ..color = const Color(0xffffe5a0).withOpacity(.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    _drawGem(
      canvas,
      Offset(rect.center.dx, rect.bottom - 1),
      23,
      accent,
    );
  }

  void _paintSideCrests(Canvas canvas) {
    final x = style._centerCrests ? 160.0 : 305.0;
    _drawCrest(canvas, Offset(x, 105), 'A', _blueDeep, _blue);
    _drawCrest(canvas, Offset(_width - x, 105), 'B', _redDeep, _red);
  }

  void _drawCrest(
    Canvas canvas,
    Offset center,
    String letter,
    Color shieldColor,
    Color accent,
  ) {
    _drawLaurel(canvas, center.translate(0, 8), accent, spread: 1.0);
    final shield = Path()
      ..moveTo(center.dx - 78, center.dy - 48)
      ..lineTo(center.dx + 78, center.dy - 48)
      ..lineTo(center.dx + 70, center.dy + 42)
      ..quadraticBezierTo(
        center.dx + 62,
        center.dy + 91,
        center.dx,
        center.dy + 115,
      )
      ..quadraticBezierTo(
        center.dx - 62,
        center.dy + 91,
        center.dx - 70,
        center.dy + 42,
      )
      ..close();
    canvas.drawPath(
      shield,
      Paint()
        ..color = const Color(0xff05070c)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      shield,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xfffff1b0),
            Color(0xffbd7a21),
            Color(0xffffe69a),
            Color(0xff8d4b12),
          ],
        ).createShader(
          Rect.fromCenter(center: center, width: 180, height: 190),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeJoin = StrokeJoin.round,
    );
    final inner = Path()
      ..moveTo(center.dx - 64, center.dy - 38)
      ..lineTo(center.dx + 64, center.dy - 38)
      ..lineTo(center.dx + 58, center.dy + 39)
      ..quadraticBezierTo(
        center.dx + 52,
        center.dy + 80,
        center.dx,
        center.dy + 99,
      )
      ..quadraticBezierTo(
        center.dx - 52,
        center.dy + 80,
        center.dx - 58,
        center.dy + 39,
      )
      ..close();
    canvas.drawPath(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [shieldColor.withOpacity(.95), const Color(0xff111824)],
        ).createShader(
          Rect.fromCenter(center: center, width: 140, height: 160),
        ),
    );
    _drawCrown(canvas, center.translate(0, -60), .82);
    _drawText(
      canvas,
      letter,
      center.translate(0, 14),
      82,
      const Color(0xfff4f6ff),
      shadows: const [
        Shadow(color: Colors.black, blurRadius: 5, offset: Offset(3, 4)),
        Shadow(color: Color(0xffffe5a0), blurRadius: 8),
      ],
    );
    _drawGem(canvas, center.translate(0, 112), 18, accent);
  }

  void _paintRoyalCrests(Canvas canvas) {
    _drawRoyalInsignia(canvas, const Offset(494, 84), _blue, facingRight: true);
    _drawRoyalInsignia(canvas, const Offset(954, 84), _red, facingRight: false);

    final rail = RRect.fromRectAndRadius(
      const Rect.fromLTWH(702, 157, 44, 754),
      const Radius.circular(20),
    );
    canvas.drawRRect(
      rail,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, _blue, _red, Colors.transparent],
        ).createShader(rail.outerRect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15),
    );

    const title = Rect.fromLTWH(644, 283, 160, 269);
    _drawRoyalShield(canvas, title);
    _drawCrown(canvas, const Offset(724, 274), .95);
    _drawText(
      canvas, 'تگڑا', const Offset(724, 370), 60, _gold,
      direction: TextDirection.rtl,
    );
    _drawText(
      canvas, 'مقابلہ', const Offset(724, 441), 52, const Color(0xfffff6e0),
      direction: TextDirection.rtl,
    );
    _drawGem(canvas, const Offset(724, 542), 19, _red);
    _drawGem(canvas, const Offset(724, 597), 17, _blue);

    const versus = Rect.fromLTWH(655, 641, 138, 173);
    _drawRoyalShield(canvas, versus);
    _drawText(canvas, 'VS', const Offset(724, 711), 78, _gold);
    _drawGem(canvas, const Offset(724, 807), 16, _red);
  }

  void _drawRoyalShield(Canvas canvas, Rect rect) {
    final center = rect.center.dx;
    final path = Path()
      ..moveTo(center, rect.top)
      ..lineTo(rect.right, rect.top + 28)
      ..lineTo(rect.right - 9, rect.bottom - 55)
      ..quadraticBezierTo(
        rect.right - 12, rect.bottom - 28, center, rect.bottom,
      )
      ..quadraticBezierTo(
        rect.left + 12, rect.bottom - 28, rect.left + 9, rect.bottom - 55,
      )
      ..lineTo(rect.left, rect.top + 28)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_blueDeep, const Color(0xff090a14), _redDeep],
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xff0b080f)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_gold, const Color(0xff9f501c), _gold, const Color(0xffd18b36)],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawRoyalInsignia(
    Canvas canvas,
    Offset center,
    Color accent, {
    required bool facingRight,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(facingRight ? 1 : -1, 1);
    final outline = style == TagraMuqabalaStyle.sapphireCrimson
        // Angular lion profile with a faceted mane.
        ? (Path()
          ..moveTo(-108, 45)
          ..lineTo(-88, 4)
          ..lineTo(-114, 15)
          ..lineTo(-77, -26)
          ..lineTo(-36, -48)
          ..lineTo(-45, -66)
          ..lineTo(-12, -58)
          ..lineTo(-1, -42)
          ..lineTo(37, -33)
          ..lineTo(49, -8)
          ..lineTo(77, 0)
          ..lineTo(62, 19)
          ..lineTo(40, 20)
          ..lineTo(56, 36)
          ..quadraticBezierTo(27, 52, 3, 30)
          ..quadraticBezierTo(-35, 63, -108, 45)
          ..close())
        // Swept feather crest around a central jewel.
        : (Path()
          ..moveTo(-113, -59)
          ..quadraticBezierTo(-41, -49, -8, -4)
          ..lineTo(35, -30)
          ..lineTo(64, 3)
          ..lineTo(32, 42)
          ..quadraticBezierTo(-34, 63, -99, 22)
          ..lineTo(-57, 32)
          ..quadraticBezierTo(-95, 10, -111, -22)
          ..lineTo(-60, 1)
          ..close());
    canvas.drawPath(
      outline,
      Paint()
        ..shader = LinearGradient(
          colors: [accent, const Color(0xff101024), const Color(0xff713617)],
        ).createShader(const Rect.fromLTWH(-113, -66, 190, 129)),
    );
    canvas.drawPath(
      outline,
      Paint()
        ..color = _gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < 3; i++) {
      final startY = -27.0 + i * 18;
      final facet = Path()
        ..moveTo(-69.0 + i * 6, startY)
        ..quadraticBezierTo(-38, startY + 2, -9, startY + 22);
      canvas.drawPath(
        facet,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
    _drawGem(canvas, const Offset(27, -7), 13, accent);
    canvas.restore();
  }

  void _paintTitleBadge(Canvas canvas) {
    _drawLaurel(canvas, const Offset(724, 158), _gold, spread: 1.6);
    final rect = const Rect.fromLTWH(477, 57, 494, 205);
    final path = Path()
      ..moveTo(rect.left + 52, rect.top)
      ..lineTo(rect.right - 52, rect.top)
      ..lineTo(rect.right - 7, rect.top + 47)
      ..lineTo(rect.right, rect.top + 133)
      ..lineTo(rect.right - 49, rect.bottom - 11)
      ..lineTo(rect.center.dx, rect.bottom + 5)
      ..lineTo(rect.left + 49, rect.bottom - 11)
      ..lineTo(rect.left, rect.top + 133)
      ..lineTo(rect.left + 7, rect.top + 47)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xff090b12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 28
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xfffff4bd),
            Color(0xffc17b1d),
            Color(0xffffdf78),
            Color(0xff85440d),
            Color(0xffffeaa0),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 21
        ..strokeJoin = StrokeJoin.round,
    );
    final inner = Path()
      ..moveTo(rect.left + 35, rect.top + 16)
      ..lineTo(rect.right - 35, rect.top + 16)
      ..lineTo(rect.right - 24, rect.top + 126)
      ..lineTo(rect.center.dx, rect.bottom - 16)
      ..lineTo(rect.left + 24, rect.top + 126)
      ..close();
    canvas.drawPath(
      inner,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff310e10), Color(0xff090b13), Color(0xff48120e)],
        ).createShader(rect),
    );
    _drawCrown(canvas, const Offset(724, 52), 1.42);
    _drawText(
      canvas,
      'TAGRA',
      const Offset(724, 127),
      68,
      const Color(0xfff6f7ff),
      shadows: const [
        Shadow(color: Colors.black, blurRadius: 5, offset: Offset(3, 4)),
        Shadow(color: Color(0xffaab9d3), blurRadius: 8),
      ],
    );
    _drawText(
      canvas,
      'MUQABLA',
      const Offset(724, 194),
      67,
      const Color(0xffffd34d),
      shadows: const [
        Shadow(color: Colors.black, blurRadius: 5, offset: Offset(3, 4)),
        Shadow(color: Color(0xffe45c0c), blurRadius: 10),
      ],
    );
    _drawGem(canvas, const Offset(724, 267), 29, _red);
  }

  void _paintVersusEmblem(Canvas canvas) {
    const center = Offset(724, 583);
    final circle = Rect.fromCircle(center: center, radius: 151);
    canvas.drawCircle(
      center,
      157,
      Paint()
        ..color = _blue.withOpacity(.38)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 25),
    );
    canvas.drawCircle(
      center,
      157,
      Paint()
        ..color = _red.withOpacity(.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 19
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawCircle(
      center,
      148,
      Paint()
        ..color = const Color(0xff090c14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 25,
    );
    canvas.drawArc(
      circle,
      math.pi / 2,
      math.pi,
      false,
      Paint()
        ..color = _blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15,
    );
    canvas.drawArc(
      circle,
      -math.pi / 2,
      math.pi,
      false,
      Paint()
        ..color = _red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15,
    );
    canvas.drawCircle(
      center,
      129,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xff38404c), Color(0xff141a25), Color(0xff05070d)],
        ).createShader(circle),
    );
    canvas.drawCircle(
      center,
      129,
      Paint()
        ..color = _gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );

    final bolt = Path()
      ..moveTo(754, 420)
      ..lineTo(684, 560)
      ..lineTo(738, 560)
      ..lineTo(666, 747)
      ..lineTo(791, 574)
      ..lineTo(738, 574)
      ..close();
    canvas.drawPath(
      bolt,
      Paint()
        ..color = const Color(0xff080b12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      bolt,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xfffff6c0), Color(0xffffbf27), Color(0xffd45a0d)],
        ).createShader(const Rect.fromLTWH(660, 420, 135, 330)),
    );
    _drawText(
      canvas,
      'VS',
      center.translate(0, 7),
      137,
      const Color(0xffffc83e),
      shadows: const [
        Shadow(color: Colors.black, blurRadius: 8, offset: Offset(5, 7)),
        Shadow(color: Color(0xffff7c13), blurRadius: 12),
      ],
    );
  }

  void _paintNamePlates(Canvas canvas) {
    _drawNamePlate(
      canvas,
      const Rect.fromLTWH(43, 944, 630, 96),
      style._centerCrests
          ? _blueDeep
          : style == TagraMuqabalaStyle.amethystInferno
          ? const Color(0xff4b216f)
          : const Color(0xff063f78),
      _blue,
    );
    _drawNamePlate(
      canvas,
      const Rect.fromLTWH(775, 944, 630, 96),
      style._centerCrests
          ? _redDeep
          : style == TagraMuqabalaStyle.amethystInferno
          ? const Color(0xff862b1b)
          : const Color(0xff790f0d),
      _red,
    );
    final connector = Path()
      ..moveTo(640, 943)
      ..lineTo(724, 1005)
      ..lineTo(808, 943)
      ..lineTo(724, 1061)
      ..close();
    canvas.drawPath(
      connector,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xfffff2b5), Color(0xffb16a18), Color(0xffffdf70)],
        ).createShader(const Rect.fromLTWH(640, 943, 168, 118)),
    );
    canvas.drawPath(
      connector,
      Paint()
        ..color = const Color(0xff4a2108)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    _drawGem(canvas, const Offset(724, 1000), 21, _gold);
  }

  void _drawNamePlate(Canvas canvas, Rect rect, Color fill, Color accent) {
    final path = Path()
      ..moveTo(rect.left + 46, rect.top)
      ..lineTo(rect.right - 48, rect.top)
      ..lineTo(rect.right, rect.center.dy)
      ..lineTo(rect.right - 48, rect.bottom)
      ..lineTo(rect.left + 46, rect.bottom)
      ..lineTo(rect.left, rect.center.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = accent.withOpacity(.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xfffff2b7),
            Color(0xffb97822),
            Color(0xffffe28a),
            Color(0xff8b4c13),
          ],
        ).createShader(rect),
    );
    final inset = rect.deflate(11);
    final inner = Path()
      ..moveTo(inset.left + 37, inset.top)
      ..lineTo(inset.right - 37, inset.top)
      ..lineTo(inset.right - 2, inset.center.dy)
      ..lineTo(inset.right - 37, inset.bottom)
      ..lineTo(inset.left + 37, inset.bottom)
      ..lineTo(inset.left + 2, inset.center.dy)
      ..close();
    canvas.drawPath(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent.withOpacity(.55), fill, fill.withOpacity(.92)],
        ).createShader(inset),
    );
    canvas.drawPath(
      inner,
      Paint()
        ..color = accent.withOpacity(.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    for (final side in [true, false]) {
      final x = side ? rect.left + 27 : rect.right - 27;
      final chevron = Path()
        ..moveTo(x, rect.center.dy - 18)
        ..lineTo(x + (side ? 16 : -16), rect.center.dy)
        ..lineTo(x, rect.center.dy + 18);
      canvas.drawPath(
        chevron,
        Paint()
          ..color = const Color(0xffffedb3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  void _paintOuterFrame(Canvas canvas) {
    final outer = Path()
      ..moveTo(38, 8)
      ..lineTo(_width - 38, 8)
      ..lineTo(_width - 8, 38)
      ..lineTo(_width - 8, _height - 38)
      ..lineTo(_width - 38, _height - 8)
      ..lineTo(38, _height - 8)
      ..lineTo(8, _height - 38)
      ..lineTo(8, 38)
      ..close();
    canvas.drawPath(
      outer,
      Paint()
        ..color = const Color(0xff05070c)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 24,
    );
    canvas.drawPath(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xfffff5c5),
            Color(0xffa45e17),
            Color(0xffffe99a),
            Color(0xff8e4e14),
            Color(0xffffe7a0),
          ],
        ).createShader(const Rect.fromLTWH(0, 0, _width, _height))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15,
    );
    final inner = Path()
      ..moveTo(47, 25)
      ..lineTo(_width - 47, 25)
      ..lineTo(_width - 25, 47)
      ..lineTo(_width - 25, _height - 47)
      ..lineTo(_width - 47, _height - 25)
      ..lineTo(47, _height - 25)
      ..lineTo(25, _height - 47)
      ..lineTo(25, 47)
      ..close();
    canvas.drawPath(
      inner,
      Paint()
        ..color = const Color(0xffffe9a2).withOpacity(.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _paintCornerAccents(Canvas canvas) {
    for (final point in [
      const Offset(42, 42),
      const Offset(1406, 42),
      const Offset(42, 1044),
      const Offset(1406, 1044),
    ]) {
      _drawGem(canvas, point, 19, _gold);
    }
  }

  void _drawCrown(Canvas canvas, Offset center, double scale) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    final crown = Path()
      ..moveTo(-57, 24)
      ..lineTo(-48, -24)
      ..lineTo(-20, 1)
      ..lineTo(0, -55)
      ..lineTo(22, 1)
      ..lineTo(49, -25)
      ..lineTo(58, 24)
      ..close();
    canvas.drawPath(
      crown,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xfffff7bd),
            Color(0xffffd03f),
            Color(0xffa65a0e),
          ],
        ).createShader(const Rect.fromLTWH(-60, -58, 120, 90)),
    );
    canvas.drawRect(
      const Rect.fromLTRB(-57, 22, 58, 38),
      Paint()..color = const Color(0xffffcf45),
    );
    for (final point in [
      const Offset(-48, -24),
      const Offset(-20, 1),
      const Offset(0, -55),
      const Offset(22, 1),
      const Offset(49, -25),
    ]) {
      canvas.drawCircle(point, 7, Paint()..color = const Color(0xfffff2b5));
    }
    _drawGem(canvas, const Offset(0, 15), 10, const Color(0xffdf2116));
    canvas.restore();
  }

  void _drawLaurel(
    Canvas canvas,
    Offset center,
    Color color, {
    double spread = 1,
  }) {
    for (var i = 0; i < 10; i++) {
      final y = -84.0 + i * 18;
      for (final direction in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(
          center.dx + direction * (78 + i * 4) * spread,
          center.dy + y,
        );
        canvas.rotate(direction * -.52);
        canvas.drawOval(
          const Rect.fromLTWH(-8, -17, 16, 34),
          Paint()
            ..shader = LinearGradient(
              colors: [
                color.withOpacity(.72),
                const Color(0xffffedac),
                color,
              ],
            ).createShader(const Rect.fromLTWH(-8, -17, 16, 34)),
        );
        canvas.restore();
      }
    }
  }

  void _drawGem(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius * .74, center.dy - radius * .22)
      ..lineTo(center.dx + radius * .62, center.dy + radius * .62)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius * .62, center.dy + radius * .62)
      ..lineTo(center.dx - radius * .74, center.dy - radius * .22)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xffffe5a0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, const Color(0xff15101a), color],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius + 4),
      Offset(center.dx, center.dy + radius - 4),
      Paint()
        ..color = Colors.white.withOpacity(.8)
        ..strokeWidth = 2,
    );
  }

  void _drawText(
    Canvas canvas,
    String value,
    Offset center,
    double fontSize,
    Color color, {
    List<Shadow> shadows = const [],
    TextDirection direction = TextDirection.ltr,
  }) {
    final isUrdu = direction == TextDirection.rtl;
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: isUrdu ? 'NotoNaskhArabic' : 'OswaldLocal',
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: isUrdu ? 0 : 1.1,
          color: color,
          shadows: shadows,
        ),
      ),
      textDirection: direction,
      textAlign: TextAlign.center,
    );
    painter.layout();
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(covariant _TagraMuqabalaPainter oldDelegate) =>
      oldDelegate.style != style ||
      oldDelegate.backgroundOnly != backgroundOnly ||
      oldDelegate.foregroundOnly != foregroundOnly;
}
