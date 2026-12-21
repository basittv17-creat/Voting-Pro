import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app_language.dart';
import 'template_photo_viewport.dart';

/// Original-size vector recreation. Portraits are user content, not artwork.
class KingNumberOneTemplate extends StatelessWidget {
  const KingNumberOneTemplate({
    super.key,
    this.photoA,
    this.photoB,
    this.nameA = 'A',
    this.nameB = 'B',
    this.preview = false,
    this.isExporting = false,
    this.scales = const {},
    this.offsets = const {},
    this.selectedSideA,
    this.photoBackgroundBuilder,
    this.photoImageBuilder,
    this.onPickPhoto,
    this.onEditName,
    this.onPhotoSelected,
    this.onPhotoTransform,
  });

  static const id = 'king_number_one';
  static const aspectRatio = 1200 / 1300;
  final File? photoA, photoB;
  final String nameA, nameB;
  final bool preview, isExporting;
  final Map<bool, double> scales;
  final Map<bool, Offset> offsets;
  final bool? selectedSideA;
  final Widget Function(bool)? photoBackgroundBuilder;
  final PhotoViewportImageBuilder? Function(bool)? photoImageBuilder;
  final ValueChanged<bool>? onPickPhoto, onEditName, onPhotoSelected;
  final void Function(bool, double, Offset)? onPhotoTransform;

  bool get editable => !preview && !isExporting;

  Widget _photo(bool side) {
    return ClipPath(
      clipper: const _KingShieldClipper(),
      child: TemplatePhotoViewport(
        faceCenteringSide: side,
        key: ValueKey('king-photo-${side ? "A" : "B"}'),
        file: preview ? null : (side ? photoA : photoB),
        background: photoBackgroundBuilder?.call(side) ??
            CustomPaint(painter: KingRadiancePainter(side)),
        imageBuilder: editable ? photoImageBuilder?.call(side) : null,
        scale: scales[side] ?? 1,
        offset: offsets[side] ?? Offset.zero,
        photoInsets: const EdgeInsets.fromLTRB(82, 82, 82, 145),
        minScale: 0.5,
        maxScale: 7,
        selected: selectedSideA == side,
        interactive: editable,
        semanticLabel: AppLanguage.tr(side ? 'Photo A' : 'Photo B'),
        onPick: onPickPhoto == null ? null : () => onPickPhoto!(side),
        onSelected: onPhotoSelected == null
            ? null
            : () => onPhotoSelected!(side),
        onTransform: !editable || onPhotoTransform == null
            ? null
            : (scale, offset) => onPhotoTransform!(side, scale, offset),
        placeholder: editable
            ? Center(
                child: Icon(Icons.add_photo_alternate_outlined,
                    size: 70, color: Colors.white.withOpacity(.8)),
              )
            : null,
      ),
    );
  }

  Widget _name(bool side) {
    final name = side ? nameA : nameB;
    final rtl = RegExp(r'[\u0600-\u06ff]').hasMatch(name);
    final style = TextStyle(
      fontFamily: rtl ? 'NotoNastaliqUrdu' : 'PlayfairDisplayLocal',
      fontWeight: FontWeight.w900,
      fontSize: 176,
      height: 1.15,
    );
    return GestureDetector(
      key: ValueKey('king-name-${side ? "A" : "B"}'),
      behavior: HitTestBehavior.opaque,
      onTap: editable && onEditName != null ? () => onEditName!(side) : null,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Stack(
            children: [
              Text(name, maxLines: 1, softWrap: false,
                  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                  style: style.copyWith(
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = 9
                      ..strokeJoin = StrokeJoin.round
                      ..color = const Color(0xff754000),
                  )),
              Text(name, maxLines: 1, softWrap: false,
                  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                  style: style.copyWith(
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = 4
                      ..color = const Color(0xffffd36b),
                  )),
              Text(name, maxLines: 1, softWrap: false,
                  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                  style: style.copyWith(
                    foreground: Paint()
                      ..shader = const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xfffffff0), Color(0xffffe385),
                          Color(0xffbb790d), Color(0xffffffff),
                          Color(0xffe6ae29)],
                        stops: [0, .24, .43, .63, 1],
                      ).createShader(const Rect.fromLTWH(0, 0, 280, 200)),
                    shadows: const [Shadow(color: Color(0xffa76000), blurRadius: 8)],
                  )),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.contain,
    child: SizedBox(
      width: 1200,
      height: 1300,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: KingNumberOnePainter(foreground: false)),
          for (final side in [true, false])
            Positioned(
              left: side ? 0 : 600,
              top: 155,
              width: 600,
              height: 680,
              child: _photo(side),
            ),
          const IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: KingNumberOnePainter()),
            ),
          ),
          for (final side in [true, false])
            Positioned(
              left: side ? 165 : 765,
              top: 805,
              width: 270,
              height: 185,
              child: _name(side),
            ),
        ],
      ),
    ),
  );
}

Path _shield() => Path()
  ..moveTo(29, 58)
  ..lineTo(115, 8)
  ..lineTo(300, 76)
  ..lineTo(485, 8)
  ..lineTo(571, 58)
  ..cubicTo(560, 200, 600, 290, 592, 397)
  ..cubicTo(588, 545, 480, 617, 300, 670)
  ..cubicTo(120, 617, 12, 545, 8, 397)
  ..cubicTo(0, 290, 40, 200, 29, 58)
  ..close();

class _KingShieldClipper extends CustomClipper<Path> {
  const _KingShieldClipper();
  @override
  Path getClip(Size size) => _shield();
  @override
  bool shouldReclip(_KingShieldClipper oldClipper) => false;
}

/// Blue and red light rays remain visible behind transparent portraits.
class KingRadiancePainter extends CustomPainter {
  const KingRadiancePainter(this.blue);
  final bool blue;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .5, size.height * .58);
    final radius = size.longestSide;
    final colors = blue
        ? const [Color(0xffe1ffff), Color(0xff008eff), Color(0xff00135a)]
        : const [Color(0xfffff4ac), Color(0xfff92b04), Color(0xff510000)];
    canvas.drawRect(Offset.zero & size, Paint()
      ..shader = ui.Gradient.radial(center, radius * .65, colors, [0, .31, 1]));
    for (var i = 0; i < 36; i++) {
      final a = i * math.pi / 18;
      final p = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + math.cos(a) * radius, center.dy + math.sin(a) * radius)
        ..lineTo(center.dx + math.cos(a + .075) * radius,
            center.dy + math.sin(a + .075) * radius)
        ..close();
      canvas.drawPath(p, Paint()..shader = ui.Gradient.radial(
        center, radius, [colors.first.withOpacity(.5), colors[1].withOpacity(0)]));
    }
  }

  @override
  bool shouldRepaint(KingRadiancePainter oldDelegate) => oldDelegate.blue != blue;
}

/// Gold, diamond, ruby, feather, and rose shapes are all genuine vector paths.
class KingNumberOnePainter extends CustomPainter {
  const KingNumberOnePainter({this.foreground = true});
  final bool foreground;
  static final _pictures = <bool, ui.Picture>{};
  static const _gold = <Color>[
    Color(0xff6b3000), Color(0xffd98508), Color(0xfffff7b0),
    Color(0xffecaf29), Color(0xff804000), Color(0xffffe899),
  ];

  Paint _metal(Rect bounds) => Paint()..shader = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: _gold,
    stops: [0, .18, .34, .54, .76, 1],
  ).createShader(bounds);

  void _rim(Canvas c, Path path, double width, {bool stones = false}) {
    final bounds = path.getBounds();
    c.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width + 7
      ..color = const Color(0xff5c2900));
    c.drawPath(path, _metal(bounds)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width);
    c.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2
      ..color = const Color(0xffffe8a4));
    if (stones) {
      for (final metric in path.computeMetrics()) {
        final count = math.max(1, (metric.length / 27).round());
        for (var i = 0; i < count; i++) {
          final t = metric.getTangentForOffset(metric.length * (i + .5) / count);
          if (t != null) _gem(c, t.position, width * .29);
        }
      }
    }
  }

  void _gem(Canvas c, Offset p, double r, {bool ruby = false}) {
    final light = ruby ? const Color(0xffffa1a1) : Colors.white;
    final dark = ruby ? const Color(0xff6d0011) : const Color(0xff63737e);
    c.drawCircle(p, r + 1.5, Paint()..color = const Color(0xff8b4c00));
    c.drawCircle(p, r, Paint()..shader = ui.Gradient.radial(
      p - Offset(r * .3, r * .45), r * 1.6, [light,
        ruby ? const Color(0xfff20b2d) : const Color(0xffe4f7ff), dark], [0, .5, 1]));
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final path = Path()
        ..moveTo(p.dx, p.dy)
        ..lineTo(p.dx + math.cos(a) * r * .95, p.dy + math.sin(a) * r * .95)
        ..lineTo(p.dx + math.cos(a + .42) * r * .72,
            p.dy + math.sin(a + .42) * r * .72)
        ..close();
      c.drawPath(path, Paint()..color = i.isEven
          ? light.withOpacity(.62) : dark.withOpacity(.5));
    }
    c.drawCircle(p - Offset(r * .26, r * .28), r * .17, Paint()..color = Colors.white);
  }

  void _spark(Canvas c, Offset p, double r, Color color) {
    c.drawCircle(p, r, Paint()..shader = ui.Gradient.radial(p, r,
      [color.withOpacity(.7), color.withOpacity(0)]));
    for (var i = 0; i < 4; i++) {
      final angle = i * math.pi / 4;
      final d = Offset(math.cos(angle), math.sin(angle));
      final cross = Offset(-d.dy, d.dx);
      final length = i.isEven ? r : r * .58;
      final path = Path()
        ..moveTo((p + d * length).dx, (p + d * length).dy)
        ..lineTo((p + cross * 2).dx, (p + cross * 2).dy)
        ..lineTo((p - d * length).dx, (p - d * length).dy)
        ..lineTo((p - cross * 2).dx, (p - cross * 2).dy)
        ..close();
      c.drawPath(path, Paint()..color = color.withOpacity(.86));
    }
    c.drawCircle(p, 3, Paint()..color = Colors.white);
  }

  void _crown(Canvas c, Offset center, double scale) {
    c.save();
    c.translate(center.dx, center.dy);
    c.scale(scale);
    final crown = Path()
      ..moveTo(-142, 29)..lineTo(-160, -55)
      ..lineTo(-93, -11)..lineTo(-112, -95)
      ..lineTo(-38, -30)..lineTo(0, -115)
      ..lineTo(38, -30)..lineTo(112, -95)
      ..lineTo(93, -11)..lineTo(160, -55)
      ..lineTo(142, 29)
      ..quadraticBezierTo(0, -4, -142, 29)..close();
    c.drawPath(crown, _metal(crown.getBounds()));
    _rim(c, crown, 7);
    for (final p in const [Offset(-160,-55), Offset(-112,-95),
      Offset(0,-115), Offset(112,-95), Offset(160,-55)]) {
      c.drawCircle(p, 12, _metal(Rect.fromCircle(center: p, radius: 12)));
      c.drawCircle(p - const Offset(3, 4), 4, Paint()..color = const Color(0xfffff5ca));
    }
    final band = Path()
      ..moveTo(-142, 25)..quadraticBezierTo(0, -14, 142, 25)
      ..lineTo(127, 59)..quadraticBezierTo(0, 25, -127, 59)..close();
    c.drawPath(band, _metal(band.getBounds()));
    _rim(c, band, 6);
    for (var i = -3; i <= 3; i++) {
      _gem(c, Offset(i * 37.0, -9 + i.abs() * 6.0), i == 0 ? 22.0 : 12.0,
        ruby: i.isEven);
      _gem(c, Offset(i * 36.0, 33 + i.abs() * 2.0), 5, ruby: i.isOdd);
    }
    _spark(c, const Offset(0,-115), 31, const Color(0xffffe6a0));
    c.restore();
  }

  Path _heart() => Path()
    ..moveTo(0, -85)
    ..cubicTo(-125, -235, -270, -150, -222, -4)
    ..cubicTo(-194, 90, -60, 170, 0, 216)
    ..cubicTo(60, 170, 194, 90, 222, -4)
    ..cubicTo(270, -150, 125, -235, 0, -85)
    ..close();

  void _wing(Canvas c, double x, double y, bool mirror) {
    c.save();
    c.translate(x, y);
    if (mirror) c.scale(-1, 1);
    for (var i = 0; i < 9; i++) {
      final t = i.toDouble();
      final p = Path()
        ..moveTo(0, 60 + 3 * t)
        ..cubicTo(-50, 39 + t * 8, -120 + t * 9, -32 + t * 10,
            -155 + t * 15, -142 + t * 23)
        ..cubicTo(-105 + t * 8, -72 + t * 17, -24, -16 + t * 7, 8, 55 + t * 3)
        ..close();
      c.drawPath(p, _metal(p.getBounds()));
      c.drawPath(p, Paint()..style = PaintingStyle.stroke
        ..strokeWidth = 2.5..color = const Color(0xff7b3a00));
      final line = Path()..moveTo(1, 57 + 3 * t)
        ..quadraticBezierTo(-64 + t * 4, 18 + t * 6,
            -140 + t * 14, -111 + t * 21);
      c.drawPath(line, Paint()..style = PaintingStyle.stroke
        ..strokeWidth = 2..color = const Color(0xffffe98d));
    }
    c.restore();
  }

  void _plate(Canvas c, double x) {
    c.save();
    c.translate(x, 899);
    final heart = _heart();
    c.drawPath(heart, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xff505159), Color(0xff030303), Color(0xff020202), Color(0xff29201a)],
      stops: [0,.23,.73,1],
    ).createShader(heart.getBounds()));
    _rim(c, heart, 29, stones: true);
    c.drawPath(heart, Paint()..style = PaintingStyle.stroke
      ..strokeWidth = 3..color = const Color(0xfffff1bd));
    _spark(c, const Offset(-112,-129), 39, Colors.white);
    _spark(c, const Offset(0,210), 35, const Color(0xffffdf7a));
    c.restore();
    _wing(c, x - 155, 896, false);
    _wing(c, x + 155, 896, true);
    _crown(c, Offset(x, 723), .46);
  }

  void _leaf(Canvas c, Offset center, double angle, double s) {
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(angle);
    c.scale(s);
    final leaf = Path()..moveTo(0, 0)
      ..quadraticBezierTo(28, -70, 88, -68)
      ..quadraticBezierTo(79, -6, 0, 0)..close();
    c.drawPath(leaf, Paint()..shader = const LinearGradient(
      colors: [Color(0xff062b04), Color(0xff279422), Color(0xff72b83c)],
    ).createShader(leaf.getBounds()));
    c.drawLine(Offset.zero, const Offset(84,-65),
      Paint()..strokeWidth = 2..color = const Color(0xffacd85b));
    for (var i = 1; i < 5; i++) {
      c.drawLine(Offset(i * 15.0, -i * 11.0), Offset(i * 12.0, -i * 11.0 - 17),
        Paint()..strokeWidth = 1.1..color = const Color(0xff67b94a));
    }
    c.restore();
  }

  void _rose(Canvas c, Offset p, double s) {
    c.save();
    c.translate(p.dx,p.dy);
    c.scale(s);
    for (var i = 0; i < 5; i++) {
      _leaf(c, Offset.zero, i * math.pi * .4 + .25, 1.05);
    }
    for (var layer = 0; layer < 5; layer++) {
      final radius = 73.0 - layer * 13;
      final n = 7 - layer ~/ 2;
      for (var j = 0; j < n; j++) {
        c.save();
        c.rotate(j * 2 * math.pi / n + layer * .49);
        final petal = Path()..moveTo(-radius * .52, 8)
          ..cubicTo(-radius * 1.15, -radius * .64,
              -radius * .17,-radius * 1.25, radius * .57,-radius * .78)
          ..cubicTo(radius * 1.08,-radius * .23,
              radius * .33, radius * .46, -radius * .52, 8)..close();
        c.drawPath(petal, Paint()..shader = const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xffff5555),Color(0xffe00012),
            Color(0xff850008),Color(0xff310005)],
        ).createShader(petal.getBounds()));
        c.drawPath(petal, Paint()..style = PaintingStyle.stroke
          ..strokeWidth = 1.3..color = const Color(0xff9c0008));
        c.restore();
      }
    }
    c.restore();
  }

  void _flourish(Canvas c) {
    for (final side in [-1.0,1.0]) {
      c.save();
      c.translate(600,1118);
      c.scale(side,1);
      for (var i=0; i<5; i++) {
        final d=i.toDouble();
        final p=Path()..moveTo(0, 36-d*8)
          ..cubicTo(80+d*18,-20-d*15, 94+d*28,-110+d*11, 173+d*10,-65+d*12)
          ..cubicTo(206+d*10,-20+d*10, 112+d*21,-8+d*10, 133+d*18,-45+d*9);
        c.drawPath(p, Paint()..style=PaintingStyle.stroke
          ..strokeCap=StrokeCap.round..strokeWidth=13
          ..color=const Color(0xff633200));
        c.drawPath(p, _metal(p.getBounds())..style=PaintingStyle.stroke
          ..strokeCap=StrokeCap.round..strokeWidth=9);
        c.drawPath(p, Paint()..style=PaintingStyle.stroke
          ..strokeCap=StrokeCap.round..strokeWidth=2..color=const Color(0xffffe7a0));
      }
      final stem=Path()..moveTo(0,-65)..cubicTo(17,-133,43,-155,8,-201)
        ..quadraticBezierTo(0,-223,8,-263);
      c.drawPath(stem,_metal(stem.getBounds())..style=PaintingStyle.stroke..strokeWidth=7);
      c.restore();
    }
    final ruby=Path()..moveTo(600,1058)..lineTo(664,1083)
      ..lineTo(600,1181)..lineTo(536,1083)..close();
    c.drawPath(ruby,Paint()..shader=const LinearGradient(
      colors:[Color(0xffffa0a4),Color(0xffdf0020),Color(0xff57000b)],
      begin:Alignment.topLeft,end:Alignment.bottomRight).createShader(ruby.getBounds()));
    _rim(c,ruby,10);
    for(final p in [
      [const Offset(600,1058),const Offset(572,1090),const Offset(536,1083)],
      [const Offset(600,1058),const Offset(628,1090),const Offset(664,1083)],
      [const Offset(572,1090),const Offset(628,1090),const Offset(600,1181)],
    ]) {
      final facet=Path()..addPolygon(p,true);
      c.drawPath(facet,Paint()..color=const Color(0xfff76c81).withOpacity(.48));
    }
    _gem(c,const Offset(600,1200),17);
    _spark(c,const Offset(628,1088),32,Colors.white);
    final star=Path();
    for(var i=0;i<10;i++){
      final angle=-math.pi/2+i*math.pi/5;
      final radius=i.isEven?40.0:17.0;
      final p=Offset(600+math.cos(angle)*radius,767+math.sin(angle)*radius);
      if(i==0){star.moveTo(p.dx,p.dy);}else{star.lineTo(p.dx,p.dy);}
    }
    star.close();
    c.drawPath(star,_metal(star.getBounds()));
    _rim(c,star,3);
  }

  ui.Picture _record() {
    final recorder=ui.PictureRecorder();
    final c=Canvas(recorder,const Rect.fromLTWH(0,0,1200,1300));
    if(!foreground){
      c.drawRect(const Rect.fromLTWH(0,0,1200,1300),Paint()
        ..shader=const LinearGradient(
          begin:Alignment.topCenter,end:Alignment.bottomCenter,
          colors:[Colors.black,Color(0xff031128),Color(0xff002335),Colors.black],
        ).createShader(const Rect.fromLTWH(0,0,1200,1300)));
      c.drawRect(const Rect.fromLTWH(0,0,1200,1300),Paint()
        ..shader=ui.Gradient.radial(const Offset(600,420),520,
          [const Color(0xffb9770a).withOpacity(.48),Colors.transparent]));
    } else {
      for(final side in [0.0,600.0]){
        c.save();c.translate(side,155);
        _rim(c,_shield(),34,stones:true);
        c.restore();
        _crown(c,Offset(side+300,155),1);
        _plate(c,side+300);
      }
      _flourish(c);
      final lower=Path()..moveTo(0,1250)..quadraticBezierTo(405,1190,600,1290)
        ..quadraticBezierTo(795,1190,1200,1250);
      _rim(c,lower,14);
      for(final x in [60.0,185.0,1015.0,1140.0]){
        _rose(c,Offset(x,x == 60 || x == 1140 ? 1100.0 : 1171.0),
          x == 60 || x == 1140 ? .79 : 1.04);
      }
      for(final x in [355.0,435.0,765.0,845.0]){
        _gem(c,Offset(x,x == 355 || x == 845 ? 1210.0 : 1230.0),
          x == 355 || x == 845 ? 33.0 : 24.0);
      }
      final random=math.Random(81);
      for(var i=0;i<190;i++){
        final x=random.nextDouble()*1200;
        final y=1245+random.nextDouble()*55;
        c.drawCircle(Offset(x,y),.7+random.nextDouble()*2.7,
          Paint()..color=const Color(0xffffcf4c).withOpacity(.25+random.nextDouble()*.65));
      }
      for(final p in const [Offset(109,126),Offset(443,59),Offset(487,167),
        Offset(45,352),Offset(563,352),Offset(637,352),Offset(1155,352),
        Offset(756,59),Offset(1090,126),Offset(54,1004),Offset(1146,1004),
        Offset(30,1193),Offset(1170,1193),Offset(300,1068),Offset(900,1068)]){
        _spark(c,p,41,const Color(0xffffe49a));
      }
    }
    return recorder.endRecording();
  }

  @override
  void paint(Canvas canvas, Size size){
    if(size.isEmpty)return;
    canvas.save();
    canvas.scale(size.width/1200,size.height/1300);
    canvas.drawPicture(_pictures.putIfAbsent(foreground,_record));
    canvas.restore();
  }

  @override
  bool shouldRepaint(KingNumberOnePainter oldDelegate)=>oldDelegate.foreground!=foreground;
}
