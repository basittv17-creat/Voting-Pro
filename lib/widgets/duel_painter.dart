import 'dart:math' as math;
import 'package:flutter/material.dart';

enum DuelArt { palace, turbo, lunar }

/// Drawn above the shared 1200x900 arena, leaving both photo windows open.
class DuelPainter extends CustomPainter {
  const DuelPainter(this.art);
  final DuelArt art;

  // Match the 440 x 420 photo viewport, including its full outer bounds.
  Path window(double x) {
    if (art == DuelArt.lunar) {
      return Path()..addOval(Rect.fromCenter(
        center: Offset(x, 468),
        width: 440,
        height: 420,
      ));
    }
    if (art == DuelArt.turbo) {
      return Path()
        ..moveTo(x-220, 317)..lineTo(x-159,258)..lineTo(x+220,258)
        ..lineTo(x+220,616)..lineTo(x+159,678)..lineTo(x-220,678)..close();
    }
    return Path()
      ..moveTo(x-220,678)..lineTo(x-220,404)
      ..cubicTo(x-220,325,x-76,318,x,258)
      ..cubicTo(x+76,318,x+220,325,x+220,404)
      ..lineTo(x+220,678)..close();
  }

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width/1200, size.height/900);
    const page = Rect.fromLTWH(0,0,1200,900);
    final palace = art == DuelArt.palace;
    final turbo = art == DuelArt.turbo;
    final colors = switch (art) {
      DuelArt.palace => const [Color(0xff04494a), Color(0xff131429), Color(0xff782346)],
      DuelArt.turbo => const [Color(0xff262933), Color(0xff090a0e), Color(0xff33132a)],
      DuelArt.lunar => const [Color(0xff251553), Color(0xff080d2d), Color(0xff064859)],
    };
    final accents = switch (art) {
      DuelArt.palace => const [Color(0xffffdb87), Color(0xffffdb87)],
      DuelArt.turbo => const [Color(0xffffdc00), Color(0xffff3883)],
      DuelArt.lunar => const [Color(0xffcb99ff), Color(0xff63ffdf)],
    };
    Paint ink(Color color) => Paint()..color=color;
    Paint pen(Color color, double width) => ink(color)
      ..style=PaintingStyle.stroke..strokeWidth=width..strokeJoin=StrokeJoin.round;
    Paint metal(Rect box, Color a) => Paint()..shader=LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [a,Colors.white,a,Color.lerp(a,Colors.black,.6)!,a,Colors.white,a],
    ).createShader(box);
    void label(String word, Offset center, double font, double width, Color color,
        {bool rtl=false}) {
      final painter=TextPainter(
        text: TextSpan(text:word, style:TextStyle(
          fontFamily:rtl ? 'NotoNaskhArabic' : 'RobotoLocal',
          fontWeight:FontWeight.w900, fontSize:font, color:color,
          fontStyle:turbo && !rtl ? FontStyle.italic : FontStyle.normal,
          shadows:const [Shadow(offset:Offset(0,4),blurRadius:5,color:Colors.black)],
        )),
        textDirection:rtl ? TextDirection.rtl : TextDirection.ltr,
        maxLines:1,
      )..layout();
      final scale=math.min(1.0,width/math.max(1.0,painter.width));
      c.save();
      c.translate(center.dx,center.dy);
      c.scale(scale);
      painter.paint(c,Offset(-painter.width/2,-painter.height/2));
      c.restore();
      painter.dispose();
    }
    void star(Offset o,double r,Color col,int points) {
      final shape=Path();
      for(int j=0;j<points*2;j++){
        final a=j*math.pi/points;
        final d=j.isEven?r:r*.38;
        final p=o+Offset(math.cos(a)*d,math.sin(a)*d);
        if(j==0){shape.moveTo(p.dx,p.dy);}else{shape.lineTo(p.dx,p.dy);}
      }
      c.drawPath(shape..close(),ink(col));
    }

    final mask=Path()..fillType=PathFillType.evenOdd..addRect(page)
      ..addPath(window(300),Offset.zero)..addPath(window(900),Offset.zero);
    c.save();
    c.clipPath(mask);
    c.drawRect(page,Paint()..shader=LinearGradient(colors:colors).createShader(page));
    if(palace){
      for(int i=0;i<=15;i++){
        for(int j=0;j<=11;j++){
          final pos=Offset(i*80.0,j*80.0);
          c.drawCircle(pos,40,pen(const Color(0x30ffdc91),1.5));
          star(pos,32,const Color(0x19ffdc91),8);
        }
      }
      for(final x in [66.0,152.0,1048.0,1134.0]){
        final y=x==66||x==1134?144.0:89.0;
        c.drawLine(Offset(x,0),Offset(x,y),pen(accents.first,2));
        final gem=Path()..moveTo(x,y-24)..lineTo(x+18,y)..lineTo(x,y+35)..lineTo(x-18,y)..close();
        c.drawPath(gem,metal(gem.getBounds(),accents.first));
        star(Offset(x,y+51),9,Colors.white,4);
      }
      for(final inset in [12.0,22.0]){
        c.drawRect(page.deflate(inset),pen(accents.first,2));
      }
      for(int i=0;i<15;i++){
        star(Offset(320+i*40.0,864),i==7?16:7,accents.first,8);
      }
    }else if(turbo){
      for(int i=-5;i<35;i++){
        final x=i*50.0;
        c.drawLine(Offset(x,0),Offset(x-420,900),pen(Colors.white10,3));
      }
      for(int i=0;i<2;i++){
        c.save();
        if(i==1){c.translate(1200,900);c.rotate(math.pi);}
        final a=accents[i];
        c.drawPath(Path()..moveTo(0,0)..lineTo(338,0)..lineTo(235,178)..lineTo(0,208)..close(),ink(a));
        for(int j=0;j<6;j++){
          c.drawLine(Offset(35+j*42.0,35),Offset(-25+j*42.0,143),pen(colors[1],18));
        }
        for(int j=0;j<8;j++){
          c.drawLine(Offset(5,285+j*42.0),Offset(54,245+j*42.0),pen(a,8));
        }
        c.restore();
      }
      c.drawPath(Path()..moveTo(617,204)..lineTo(563,456)..lineTo(614,456)
        ..lineTo(569,713)..lineTo(649,426)..lineTo(597,426)..close(),ink(Colors.white70));
      for(int i=0;i<20;i++){
        c.drawRect(Rect.fromLTWH(365+i*24.0,i.isEven?849:873,24,24),ink(Colors.white54));
      }
    }else{
      final rng=math.Random(267);
      for(int i=0;i<340;i++){
        final o=Offset(rng.nextDouble()*1200,rng.nextDouble()*900);
        if(i%14==0){star(o,7,Colors.white70,4);}
        else{c.drawCircle(o,1+rng.nextDouble()*1.6,ink(Colors.white54));}
      }
      for(int i=0;i<2;i++){
        final o=Offset(i==0?130:1070,i==0?102:124);
        c.save();c.translate(o.dx,o.dy);c.rotate(-.37);
        c.drawCircle(Offset.zero,49,Paint()..shader=RadialGradient(
          center:Alignment.topLeft,radius:1.3,colors:[Colors.white,accents[i],colors[1]],
        ).createShader(const Rect.fromLTWH(-49,-49,98,98)));
        c.drawOval(const Rect.fromLTWH(-97,-13,194,26),pen(accents[i],5));
        c.restore();
      }
      for(int i=0;i<4;i++){
        c.drawOval(Rect.fromLTWH(-130,838+i*14.0,1460,200),pen(accents[1].withAlpha(110),2));
      }
    }
    c.restore();

    for(int i=0;i<2;i++){
      final x=i==0?300.0:900.0;
      final a=accents[i];
      final shape=window(x);
      // Clip the double rim to the background so it cannot cover the photo.
      final trim = metal(shape.getBounds(), a)
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
      c.save();
      c.clipPath(mask);
      c.drawPath(shape, pen(colors[1], 36));
      c.drawPath(shape, trim..strokeWidth = 28);
      c.drawPath(shape, pen(colors[1], 18));
      c.drawPath(shape, trim..strokeWidth = 12);
      c.drawPath(shape, pen(colors[1], 4));
      c.restore();
      if(palace){
        for(final sign in [-1,1]){
          for(int j=0;j<8;j++){
            star(Offset(x+sign*247,411+j*34.0),8,a,4);
          }
        }
      }else if(!turbo){
        final orbit = Rect.fromCenter(
          center: Offset(x, 468),
          width: 494,
          height: 470,
        );
        c.drawArc(orbit,-2.75,2.16,false,pen(a,3));
        c.drawArc(orbit,.39,2.16,false,pen(a,3));
        star(Offset(x+247,468),17,a,4);
        star(Offset(x-247,468),17,a,4);
      }
      final bar=Rect.fromCenter(center:Offset(x,768),width:480,height:120);
      final plate=Path();
      if(turbo){
        plate..moveTo(x-244,828)..lineTo(x-208,708)..lineTo(x+244,708)..lineTo(x+208,828)..close();
      }else{
        plate.addRRect(RRect.fromRectAndRadius(bar,Radius.circular(palace?16:60)));
      }
      c.drawPath(plate,Paint()..shader=LinearGradient(
        begin:Alignment.topCenter,end:Alignment.bottomCenter,
        colors:[Color.lerp(colors[1],a,.23)!,colors[1],colors[1]],
      ).createShader(bar));
      c.drawPath(plate,metal(bar,a)..style=PaintingStyle.stroke..strokeWidth=6);
      if(palace){
        for(final dx in [-239.0,239.0]){star(Offset(x+dx,768),24,a,8);}
      }
      final center=Offset(turbo?x-130:x,turbo?258:234);
      final badge=Path();
      if(palace){
        star(center,69,a,8);
      }else if(turbo){
        badge..moveTo(center.dx-68,center.dy+41)..relativeLineTo(30,-82)
          ..relativeLineTo(110,0)..relativeLineTo(-30,82)..close();
      }
      if(!turbo){badge.addOval(Rect.fromCircle(center:center,radius:45));}
      c.drawPath(badge,ink(colors[1]));
      c.drawPath(badge,pen(a,5));
      label(i==0?'A':'B',center,62,78,a);
    }
    const hub=Offset(600,468);
    final emblem=Path();
    if(turbo){
      emblem..moveTo(600,376)..lineTo(685,468)..lineTo(600,560)..lineTo(515,468)..close();
    }else{
      emblem.addOval(Rect.fromCircle(center:hub,radius:73));
    }
    c.drawPath(emblem,ink(colors[1]));
    c.drawPath(emblem,metal(emblem.getBounds(),accents.first)
      ..style=PaintingStyle.stroke..strokeWidth=8);
    label('VS',hub,68,104,Colors.white);
    if(palace){
      for(final dy in [40.0,194.0]){
        c.drawLine(Offset(376,dy),Offset(824,dy),pen(accents.first,2));
        star(Offset(600,dy),18,accents.first,8);
      }
      label('تگڑا مقابلہ',const Offset(600,110),115,540,accents.first,rtl:true);
    }else if(turbo){
      label('تگڑا مقابلہ',const Offset(618,103),136,530,Colors.white,rtl:true);
      c.drawLine(const Offset(415,197),const Offset(810,197),pen(accents.last,9));
    }else{
      c.drawOval(const Rect.fromLTWH(328,22,544,161),pen(Colors.white30,2));
      label('تگڑا مقابلہ',const Offset(600,97),114,450,Colors.white,rtl:true);
      star(const Offset(872,102),18,accents.last,4);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(DuelPainter oldDelegate) => oldDelegate.art != art;
}
