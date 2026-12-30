import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_language.dart';

/// Independent of project autosaves and template changes.
class SignatureCycle {
  static const key = 'voting_pro_next_signature_v1';
  int _index = 0;
  int get index => _index;

  void restore(SharedPreferences prefs) {
    final saved = prefs.get(key);
    _index = saved is int ? saved % PosterSignature.count : 0;
  }

  Future<void> saved() async {
    _index = (_index + 1) % PosterSignature.count;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(key, _index);
    } catch (_) {
      // Keep rotating in memory even if preferences are unavailable.
    }
  }
}

class PosterSignature extends StatelessWidget {
  const PosterSignature({super.key, this.index = 0});
  final int index;
  static const double ratio = 8;
  static const _themes = [
    // Edges, centre, trim, lettering.
    (0xff080808, 0xff302517, 0xffffd37a, 0xfffff5d8),
    (0xff071735, 0xff09477a, 0xff7beaff, 0xfff1fcff),
    (0xffffe1eb, 0xfffff6ee, 0xffa31252, 0xff50102d),
    (0xff042f2a, 0xff09604c, 0xffa5ffd8, 0xfffff9dc),
    (0xff260e48, 0xff553082, 0xffebbbff, 0xfffff5ff),
    (0xfffae2ad, 0xfffffae6, 0xff87401a, 0xff3f210b),
    (0xff460d20, 0xff8b1636, 0xffffcc88, 0xfffff3ef),
    (0xff102b3c, 0xff17515a, 0xff83f7ec, 0xffedfffb),
    (0xffdbe6ff, 0xfff6faff, 0xff214799, 0xff152948),
    (0xff341605, 0xff81360e, 0xffffc374, 0xfffff6db),
    (0xff171747, 0xff39368a, 0xffb4d6ff, 0xfffdfaff),
    (0xffcff2dd, 0xfff6fff2, 0xff08624a, 0xff103f32),
    (0xff3d092f, 0xff78195d, 0xffffbadf, 0xfffff2fb),
    (0xff142035, 0xff33465c, 0xffc2ddff, 0xffffffff),
    (0xffebdbff, 0xfffff6ff, 0xff6d3290, 0xff381854),
    (0xff1c3011, 0xff40571b, 0xffe5f598, 0xffffffef),
    (0xff500e13, 0xff922425, 0xffffdb91, 0xfffff8ea),
    (0xffc9ecf8, 0xfff2feff, 0xff065b78, 0xff08344b),
  ];
  static int get count => _themes.length;
  static const _urdu = ['NotoNaskhArabic', 'Gulzar', 'Lateef', 'NotoNastaliqUrdu'];
  static const _latin = ['RobotoLocal', 'PlayfairDisplayLocal', 'OswaldLocal'];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLanguage.changes,
      builder: (context, language, child) => _buildSignature(language),
    );
  }

  Widget _buildSignature(String language) {
    final i = index % count;
    final (edge, middle, trim, ink) = _themes[i];
    final isUrdu = language == 'ur';
    const brand = 'Voting Pro';
    final line = AppLanguage.tr('This poster was made with Voting Pro');
    final brandIndex = line.indexOf(brand);
    final baseFont = isUrdu
        ? _urdu[i % _urdu.length]
        : language == 'en'
            ? _latin[i % _latin.length]
            : null; // Hindi uses the platform's native Devanagari font fallback.
    return AspectRatio(
      aspectRatio: ratio,
      child: CustomPaint(
        painter: _Band(i, Color(edge), Color(middle), Color(trim)),
        child: FractionallySizedBox(
          widthFactor: .86,
          heightFactor: .9,
          child: FittedBox(
            child: Text.rich(
              TextSpan(
                children: brandIndex < 0
                    ? [TextSpan(text: line)]
                    : [
                        TextSpan(text: line.substring(0, brandIndex)),
                        TextSpan(
                          text: isUrdu ? '\u2066Voting Pro\u2069' : brand,
                          style: TextStyle(
                            fontFamily: _latin[i % _latin.length],
                            color: Color(trim),
                            fontWeight: FontWeight.w700,
                            fontSize: 41,
                          ),
                        ),
                        TextSpan(
                          text: line.substring(brandIndex + brand.length),
                        ),
                      ],
              ),
              style: TextStyle(
                fontFamily: baseFont,
                fontSize: const [40.0, 36.0, 49.0, 32.0][i % 4],
                fontWeight: FontWeight.w600,
                color: Color(ink),
              ),
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              textScaler: TextScaler.noScaling,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ),
      ),
    );
  }
}

class _Band extends CustomPainter {
  const _Band(this.index, this.edge, this.middle, this.trim);
  final int index;
  final Color edge, middle, trim;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 800, size.height / 100);
    const bounds = Rect.fromLTWH(0, 0, 800, 100);
    final wash = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [edge, middle, edge],
    );
    canvas.drawRect(bounds, Paint()..shader = wash.createShader(bounds));
    final pen = Paint()
      ..color = trim
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = trim;
    final inset = 2.0 + (index ~/ 6) * 3;
    for (final y in [inset, 100 - inset]) {
      canvas.drawLine(Offset(0, y), Offset(800, y), pen);
    }
    for (var side = 0; side < 2; side++) {
      canvas.save();
      if (side == 1) {
        canvas.translate(800, 0);
        canvas.scale(-1, 1);
      }
      canvas.translate(27, 50);
      switch (index % 6) {
        case 0:
          canvas.drawPath(Path()..moveTo(0,-25)..lineTo(16,0)..lineTo(0,25)..lineTo(-16,0)..close(), pen);
          canvas.drawCircle(Offset.zero, 5, fill);
        case 1:
          for (final x in [-15.0, 0.0]) {
            canvas.drawPath(Path()..moveTo(x,-24)..lineTo(x+16,0)..lineTo(x,24), pen);
          }
        case 2:
          canvas.drawCircle(Offset.zero, 17, pen);
          for (var n = 0; n < 8; n++) {
            canvas.drawOval(const Rect.fromLTWH(-2,-14,4,11), fill);
            canvas.rotate(0.7853981634);
          }
        case 3:
          for (final y in [-19.0, 19.0]) {
            canvas.drawCircle(Offset(0,y), 3, fill);
          }
          canvas.drawPath(Path()..moveTo(-13,0)..lineTo(0,-12)..lineTo(13,0)..lineTo(0,12)..close(), fill);
        case 4:
          canvas.drawPath(Path()..moveTo(-14,8)..lineTo(-18,-12)..lineTo(-7,-4)..lineTo(0,-18)..lineTo(7,-4)..lineTo(18,-12)..lineTo(14,8)..close(), fill);
          canvas.drawLine(const Offset(-13,14), const Offset(13,14), pen);
        case 5:
          {
            canvas.drawPath(Path()..moveTo(0,-21)..quadraticBezierTo(2,-2,15,0)..quadraticBezierTo(2,2,0,21)..quadraticBezierTo(-2,2,-15,0)..quadraticBezierTo(-2,-2,0,-21)..close(), fill);

          }
      }
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Band oldDelegate) => index != oldDelegate.index;
}
