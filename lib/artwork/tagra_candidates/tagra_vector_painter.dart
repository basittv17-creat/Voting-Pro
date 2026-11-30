import 'package:flutter/material.dart';
import 'tagra01.dart';
import 'tagra02.dart';
import 'tagra03.dart';
import 'tagra04.dart';
import 'tagra05.dart';
import 'tagra06.dart';
import 'tagra07.dart';
import 'tagra08.dart';
import 'tagra09.dart';
import 'tagra10.dart';
import 'tagra11.dart';
import 'tagra12.dart';

/// Experimental contour artwork. Production PNG rendering is unchanged.
class TagraVectorArtwork {
  TagraVectorArtwork(this.width, this.height, this.layers);

  final int width;
  final int height;
  final List<String> layers;
  static const _alphabet =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_';
  late final List<({Color color, Path path})> shapes = _decode();

  List<({Color color, Path path})> _decode() {
    final result = <({Color color, Path path})>[];
    for (final layer in layers) {
      final parts = layer.split('|');
      final path = Path()..fillType = PathFillType.evenOdd;
      var prior = 0;
      for (final contour in parts[1].split(';')) {
        var i = 0;
        int digit() {
          final value = _alphabet.indexOf(contour[i++]);
          if (value < 0) throw const FormatException('Invalid contour');
          return value;
        }

        int unsigned() {
          var value = 0;
          var shift = 0;
          while (true) {
            final d = digit();
            value |= (d & 31) << shift;
            if (d < 32) return value;
            shift += 5;
          }
        }

        final delta = unsigned();
        prior += delta.isOdd ? -((delta + 1) ~/ 2) : delta ~/ 2;
        var x = prior % (width + 1);
        var y = prior ~/ (width + 1);
        final originX = x;
        final originY = y;
        path.moveTo(x.toDouble(), y.toDouble());
        while (i < contour.length) {
          final command = digit();
          final direction = command ~/ 16;
          var length = command % 16;
          if (length == 0) length = unsigned();
          switch (direction) {
            case 0:
              x += length;
              break;
            case 1:
              y += length;
              break;
            case 2:
              x -= length;
              break;
            case 3:
              y -= length;
              break;
          }
          if (x < 0 || x > width || y < 0 || y > height) {
            throw const FormatException('Contour outside artwork');
          }
          path.lineTo(x.toDouble(), y.toDouble());
        }
        if (x != originX || y != originY) {
          throw const FormatException('Contour is not closed');
        }
        path.close();
      }
      result.add((color: Color(int.parse(parts[0], radix: 16)), path: path));
    }
    return result;
  }
}

final tagraVectorCandidates = <String, TagraVectorArtwork>{
  'Tagra_Muqabla_01_Royal_Gold.png': TagraVectorArtwork(tagra01Width, tagra01Height, tagra01Layers),
  'Tagra_Muqabla_02_Comic_Burst.png': TagraVectorArtwork(tagra02Width, tagra02Height, tagra02Layers),
  'Tagra_Muqabla_03_Green_Crown.png': TagraVectorArtwork(tagra03Width, tagra03Height, tagra03Layers),
  'Tagra_Muqabla_04_Fire.png': TagraVectorArtwork(tagra04Width, tagra04Height, tagra04Layers),
  'Tagra_Muqabla_05_Blue_Megaphone.png': TagraVectorArtwork(tagra05Width, tagra05Height, tagra05Layers),
  'Tagra_Muqabla_06_Red_Brush.png': TagraVectorArtwork(tagra06Width, tagra06Height, tagra06Layers),
  'Tagra_Muqabla_07_Gold_Trophy.png': TagraVectorArtwork(tagra07Width, tagra07Height, tagra07Layers),
  'Tagra_Muqabla_08_Pakistan_Flag.png': TagraVectorArtwork(tagra08Width, tagra08Height, tagra08Layers),
  'Tagra_Muqabla_09_Purple_Neon.png': TagraVectorArtwork(tagra09Width, tagra09Height, tagra09Layers),
  'Tagra_Muqabla_10_Ice_Blue.png': TagraVectorArtwork(tagra10Width, tagra10Height, tagra10Layers),
  'Tagra_Muqabla_11_Royal_Ribbon.png': TagraVectorArtwork(tagra11Width, tagra11Height, tagra11Layers),
  'Tagra_Muqabla_12_Pink_Neon.png': TagraVectorArtwork(tagra12Width, tagra12Height, tagra12Layers),
};

class TagraVectorPainter extends CustomPainter {
  const TagraVectorPainter(this.artwork);

  final TagraVectorArtwork artwork;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final fitted = applyBoxFit(
      BoxFit.contain,
      Size(artwork.width.toDouble(), artwork.height.toDouble()),
      size,
    );
    final target = Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );
    canvas.save();
    canvas.translate(target.left, target.top);
    canvas.scale(target.width / artwork.width, target.height / artwork.height);
    // Shared region edges must not introduce transparent seams.
    final paint = Paint()..isAntiAlias = false;
    for (final shape in artwork.shapes) {
      paint.color = shape.color;
      canvas.drawPath(shape.path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TagraVectorPainter oldDelegate) =>
      oldDelegate.artwork != artwork;
}
