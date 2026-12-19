import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart' show ZLibDecoder;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Each row consists of horizontal strokes with a length and RGBA endpoints.
/// Single-point strokes only carry one color. The source coordinate system
/// matches the original frame and its transparent photo apertures.
({int width, int height, Uint8List pixels}) paintTemplateLines(Uint8List bytes) {
  final data = ZLibDecoder().decodeBytes(bytes);
  final width = data[0] | (data[1] << 8);
  final height = data[2] | (data[3] << 8);
  if (width == 0 || height == 0 || width * height > 4096 * 4096) {
    throw const FormatException('Invalid template dimensions');
  }
  final pixels = Uint8List(width * height * 4);
  var p = 4;
  var out = 0;
  for (var y = 0; y < height; y++) {
    var x = 0;
    while (x < width) {
      final count = data[p++];
      if (count == 0 || x + count > width) {
        throw const FormatException('Invalid template stroke');
      }
      final last = count - 1;
      final divisor = last == 0 ? 1 : last;
      for (var j = 0; j < count; j++) {
        final alpha = last == 0 ? data[p+3] :
            (data[p+3]*(last-j)+data[p+7]*j+last~/2) ~/ last;
        for (var k = 0; k < 3; k++) {
          final color = last == 0 ? data[p+k] :
              (data[p+k]*(last-j)+data[p+4+k]*j+last~/2) ~/ divisor;
          pixels[out++] = (color * alpha + 127) ~/ 255;
        }
        pixels[out++] = alpha;
      }
      p += count == 1 ? 4 : 8;
      x += count;
    }
  }
  if (p != data.length) throw const FormatException('Trailing template data');
  return (width: width, height: height, pixels: pixels);
}

class _StrokeProvider extends ImageProvider<String> {
  const _StrokeProvider(this.path, this.width);
  final String path;
  final int? width;

  @override
  Future<String> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture('$path@$width');

  @override
  ImageStreamCompleter loadImage(String key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(_render());

  Future<ImageInfo> _render() async {
    final data = await rootBundle.load(path);
    final art = await compute(paintTemplateLines, Uint8List.sublistView(data));
    final buffer = await ui.ImmutableBuffer.fromUint8List(art.pixels);
    try {
      final descriptor = ui.ImageDescriptor.raw(buffer, width: art.width,
          height: art.height, pixelFormat: ui.PixelFormat.rgba8888);
      try {
        final codec = await descriptor.instantiateCodec(targetWidth: width);
        try {
          final frame = await codec.getNextFrame();
          return ImageInfo(image: frame.image);
        } finally {
          codec.dispose();
        }
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }
}

class TemplateArtwork extends StatelessWidget {
  const TemplateArtwork(this.id, {super.key, required this.fit,
      this.cacheWidth, this.gaplessPlayback = false,
      this.filterQuality = FilterQuality.medium});
  final String id;
  final BoxFit fit;
  final int? cacheWidth;
  final bool gaplessPlayback;
  final FilterQuality filterQuality;

  @override
  Widget build(BuildContext context) {
    // Support legacy name-plate identifiers in the editor.
    final path = id.replaceFirst(RegExp(r'\.png$'), '.lines');
    return Image(image: _StrokeProvider(path, cacheWidth), fit: fit,
        gaplessPlayback: gaplessPlayback, filterQuality: filterQuality);
  }
}
