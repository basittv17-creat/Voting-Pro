import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'frame_paths.dart';

/// All twelve styles now use the production vector renderer.
const proceduralFramePreviewEnabled = true;

enum ProceduralFrame {
  royalGold('assets/stylish_frames/01_royal_gold_frame.png'),
  elegantGold('assets/stylish_frames/02_elegant_gold_frame.png'),
  luxuryGold('assets/stylish_frames/03_luxury_gold_frame.png'),
  modernGold('assets/stylish_frames/04_modern_gold_frame.png'),
  redGlow('assets/stylish_frames/05_red_glow_frame.png'),
  greenGlow('assets/stylish_frames/06_green_glow_frame.png'),
  goldenLight('assets/stylish_frames/07_golden_light_frame.png'),
  blueLight('assets/stylish_frames/08_blue_light_frame.png'),
  multiColor('assets/stylish_frames/09_multi_color_frame.png'),
  diamond('assets/stylish_frames/10_diamond_frame.png'),
  shine('assets/stylish_frames/11_shine_frame.png'),
  goldenBorder('assets/stylish_frames/12_golden_border_frame.png');

  const ProceduralFrame(this.asset);
  final String asset;

  static ProceduralFrame? forAsset(String asset) {
    for (final frame in values) {
      if (frame.asset == asset) return frame;
    }
    return null;
  }
}

/// Shared by the gallery, classic poster, template thumbnails and export.
/// Existing saved PNG identifiers resolve to the same designs without
/// accessing a raster asset. The old preview flag is retained for callers,
/// but can no longer select the retired PNG renderer.
class FrameArtwork extends StatelessWidget {
  const FrameArtwork(
    this.asset, {
    super.key,
    required this.fit,
    this.width,
    this.height,
    this.gaplessPlayback = false,
    this.preview = proceduralFramePreviewEnabled,
    this.thumbnail = false,
  });

  final String asset;
  final BoxFit fit;
  final double? width, height;
  final bool gaplessPlayback, preview;
  final bool thumbnail;

  @override
  Widget build(BuildContext context) {
    final frame = ProceduralFrame.forAsset(asset);
    if (frame == null) {
      // Preserve compatibility with other assets passed to the shared picker.
      return Image.asset(
        asset,
        fit: fit,
        width: width,
        height: height,
        gaplessPlayback: gaplessPlayback,
      );
    }
    return SizedBox(
      width: width,
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.hasBoundedWidth &&
                  constraints.hasBoundedHeight
              ? constraints.biggest
              : constraints.constrain(ProceduralFramePainter.referenceSize);
          return RepaintBoundary(
            child: CustomPaint(
              size: size,
              isComplex: true,
              painter: ProceduralFramePainter(frame, fit: fit),
            ),
          );
        },
      ),
    );
  }
}

class ProceduralFramePainter extends CustomPainter {
  const ProceduralFramePainter(this.frame, {this.fit = BoxFit.fill});

  final ProceduralFrame frame;
  final BoxFit fit;
  static const referenceSize = Size(1200, 900);

  // Cache at most twelve immutable vector display lists. No raster frames
  // or original PNG files are decoded, retained or bundled.
  static final _pictures = <ProceduralFrame, ui.Picture>{};

  static ui.Picture _record(ProceduralFrame frame) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & referenceSize);
    for (final line in stylishFramePaths[frame.asset]!.trim().split('\n')) {
      final path = Path()..fillType = PathFillType.evenOdd;
      for (final ring in line.substring(9).split('/')) {
        final points = ring.split(' ').map(double.parse).toList();
        path.moveTo(points[0], points[1]);
        for (var i = 2; i < points.length; i += 2) {
          path.lineTo(points[i], points[i + 1]);
        }
        path.close();
      }
      canvas.drawPath(
        path,
        Paint()..color = Color(int.parse(line.substring(0, 8), radix: 16)),
      );
    }
    return recorder.endRecording();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final fitted = applyBoxFit(fit, referenceSize, size);
    final source = Alignment.center.inscribe(
      fitted.source,
      Offset.zero & referenceSize,
    );
    final target = Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );
    if (source.isEmpty || target.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(target.left, target.top);
    canvas.scale(target.width / source.width, target.height / source.height);
    canvas.translate(-source.left, -source.top);
    canvas.drawPicture(_pictures.putIfAbsent(frame, () => _record(frame)));
    canvas.restore();
  }

  @override
  bool shouldRepaint(ProceduralFramePainter oldDelegate) =>
      frame != oldDelegate.frame || fit != oldDelegate.fit;
}
