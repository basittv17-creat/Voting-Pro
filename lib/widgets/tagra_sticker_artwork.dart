import 'dart:ui' show Picture, PictureRecorder;

import 'package:flutter/material.dart';

import 'tagra_sticker_paths/sticker_01.dart';
import 'tagra_sticker_paths/sticker_02.dart';
import 'tagra_sticker_paths/sticker_03.dart';
import 'tagra_sticker_paths/sticker_04.dart';
import 'tagra_sticker_paths/sticker_05.dart';
import 'tagra_sticker_paths/sticker_06.dart';
import 'tagra_sticker_paths/sticker_07.dart';
import 'tagra_sticker_paths/sticker_08.dart';
import 'tagra_sticker_paths/sticker_09.dart';
import 'tagra_sticker_paths/sticker_10.dart';
import 'tagra_sticker_paths/sticker_11.dart';
import 'tagra_sticker_paths/sticker_12.dart';

part 'tagra_sticker_variants.dart';

typedef _StickerPaths = ({
  double width,
  double height,
  List<(int, String)> layers,
});

const _legacyDirectory = 'assets/tagra_muqabla_stickers/';

// Saved projects already use these identifiers.
const _stickers = <String, _StickerPaths>{
  '${_legacyDirectory}Tagra_Muqabla_01_Royal_Gold.png': sticker01,
  '${_legacyDirectory}Tagra_Muqabla_02_Comic_Burst.png': sticker02,
  '${_legacyDirectory}Tagra_Muqabla_03_Green_Crown.png': sticker03,
  '${_legacyDirectory}Tagra_Muqabla_04_Fire.png': sticker04,
  '${_legacyDirectory}Tagra_Muqabla_05_Blue_Megaphone.png': sticker05,
  '${_legacyDirectory}Tagra_Muqabla_06_Red_Brush.png': sticker06,
  '${_legacyDirectory}Tagra_Muqabla_07_Gold_Trophy.png': sticker07,
  '${_legacyDirectory}Tagra_Muqabla_08_Pakistan_Flag.png': sticker08,
  '${_legacyDirectory}Tagra_Muqabla_09_Purple_Neon.png': sticker09,
  '${_legacyDirectory}Tagra_Muqabla_10_Ice_Blue.png': sticker10,
  '${_legacyDirectory}Tagra_Muqabla_11_Royal_Ribbon.png': sticker11,
  '${_legacyDirectory}Tagra_Muqabla_12_Pink_Neon.png': sticker12,
};

class TagraStickerArtwork extends StatelessWidget {
  const TagraStickerArtwork(this.stickerId, {super.key});

  static final ids = List<String>.unmodifiable([
    ..._stickers.keys,
    ..._variants.keys,
  ]);
  static final _drawings = <String, _StickerDrawing>{};

  final String stickerId;

  @override
  Widget build(BuildContext context) {
    final drawing = _drawings.putIfAbsent(
      stickerId,
      () {
        final variant = _variants[stickerId];
        return _StickerDrawing(
          variant?.artwork ?? _stickers[stickerId]!,
          variant: variant,
        );
      },
    );
    return LayoutBuilder(
      builder: (context, constraints) => CustomPaint(
        size: constraints.biggest,
        painter: _TagraStickerPainter(drawing, constraints.biggest),
      ),
    );
  }
}

Path _readPath(String commands) {
  final path = Path()..fillType = PathFillType.evenOdd;
  for (final command in commands.split(' ')) {
    if (command == 'Z') {
      path.close();
      continue;
    }
    final comma = command.indexOf(',');
    final x = double.parse(command.substring(1, comma));
    final y = double.parse(command.substring(comma + 1));
    if (command.startsWith('M')) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  return path;
}

class _StickerDrawing {
  _StickerDrawing(_StickerPaths paths, {_StickerVariant? variant})
      : size = variant == null
            ? Size(paths.width, paths.height)
            : _StickerVariant.viewport {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & size)
      ..clipRect(Offset.zero & size);
    final paint = Paint();
    void draw(Path path, Color color) {
      canvas.drawPath(path, paint..color = color);
      _paintedPaths.add((bounds: path.getBounds(), path: path));
    }

    if (variant != null) {
      for (final (color, commands) in variant.frame) {
        draw(_readPath(commands), Color(color));
      }
    }
    final offset = Offset(
      (size.width - paths.width) / 2,
      (size.height - paths.height) / 2,
    );
    for (final (argb, commands) in paths.layers) {
      final path = _readPath(commands);
      final color = Color(argb);
      if (variant == null) {
        draw(path, color);
      } else {
        draw(path.shift(offset), variant.recolor(color));
      }
    }
    picture = recorder.endRecording();
  }

  final Size size;
  final _paintedPaths = <({Rect bounds, Path path})>[];
  late final Picture picture;

  bool contains(Offset point) => _paintedPaths.any(
        (layer) => layer.bounds.contains(point) && layer.path.contains(point),
      );
}

class _TagraStickerPainter extends CustomPainter {
  _TagraStickerPainter(this.drawing, Size size)
      : _artworkBounds = Alignment.center.inscribe(
          applyBoxFit(BoxFit.contain, drawing.size, size).destination,
          Offset.zero & size,
        );

  final _StickerDrawing drawing;
  final Rect _artworkBounds;

  @override
  void paint(Canvas canvas, Size size) {
    if (_artworkBounds.isEmpty) return;

    canvas.save();
    canvas.translate(_artworkBounds.left, _artworkBounds.top);
    final scale = _artworkBounds.width / drawing.size.width;
    canvas.scale(scale);
    canvas.drawPicture(drawing.picture);
    canvas.restore();
  }

  @override
  bool hitTest(Offset position) {
    if (!_artworkBounds.contains(position)) return false;
    final scale = drawing.size.width / _artworkBounds.width;
    return drawing.contains(
      (position - _artworkBounds.topLeft) * scale,
    );
  }

  @override
  bool shouldRepaint(_TagraStickerPainter oldDelegate) =>
      !identical(oldDelegate.drawing, drawing) ||
      oldDelegate._artworkBounds != _artworkBounds;
}
