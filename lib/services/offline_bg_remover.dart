import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_litert/flutter_litert.dart';
import 'package:image/image.dart' as img;

import 'web_segmentation_stub.dart'
    if (dart.library.js_interop) 'web_segmentation.dart';

/// All processing is local to the device. No upload, account, API or network.
class OfflineBgRemover {
  OfflineBgRemover._();

  static const modelAsset = 'assets/models/selfie_segmenter.tflite';

  /// Limit editor memory on low-end devices; keep a good poster-resolution PNG.
  static Future<Uint8List> prepare(Uint8List original) =>
      compute(_prepareImage, original);

  static Future<PreparedCutout> open(Uint8List source, Uint8List? applied) =>
      compute(_openCutout, (source, applied));

  static Future<Uint8List> compose(
    Uint8List sourcePng,
    Uint8List alpha,
  ) =>
      compute(_composeImage, <Object>[sourcePng, alpha]);

  static Future<Uint8List> composeCutout(
    Uint8List original,
    Uint8List alpha,
    int maskWidth,
    int maskHeight,
  ) =>
      compute(_composeCutout, (original, alpha, maskWidth, maskHeight, false));

  static Future<Uint8List> composeBrushPreview(
    Uint8List preview,
    Uint8List alpha,
    int maskWidth,
    int maskHeight,
  ) =>
      compute(_composeCutout, (preview, alpha, maskWidth, maskHeight, true));

  /// MediaPipe's selfie segmentation graph uses the [0,1] float range.
  static double normalizeMediaPipeChannel(double channel) =>
      (channel / 255.0).clamp(0.0, 1.0).toDouble();

  /// Predict a person mask with the model bundled inside the installed APK.
  /// Other subjects can still be cut out using the manual Erase/Restore tools.
  static Future<Uint8List> autoMask(
    Uint8List sourcePng,
    int width,
    int height,
  ) async {
    final model = await rootBundle.load(modelAsset);
    final bytes =
        model.buffer.asUint8List(model.offsetInBytes, model.lengthInBytes);
    if (kIsWeb) {
      final confidence = await segmentPhotoOnWeb(bytes, sourcePng);
      final photo = await decodeBrowserPhoto(sourcePng);
      if (confidence.length != photo.width * photo.height) {
        throw const FormatException('Invalid segmentation mask dimensions');
      }
      for (var index = 0; index < confidence.length; index++) {
        confidence[index] = _foregroundConfidence(confidence[index]);
      }
      final alpha =
          resizeSoftMask(confidence, photo.width, photo.height, width, height);
      if (photo.width == width && photo.height == height)
        refineSoftEdges(alpha, photo);
      return alpha;
    }
    return compute(_inferMask, (bytes, sourcePng, width, height));
  }

  static Uint8List _inferMask((Uint8List, Uint8List, int, int) inputData) {
    final (model, sourcePng, width, height) = inputData;
    final image = img.decodeImage(sourcePng);
    if (image == null) throw const FormatException('Cannot read image');
    final options = InterpreterOptions();
    late final Interpreter interpreter;
    try {
      options.addMediaPipeCustomOps();
      interpreter = Interpreter.fromBuffer(model, options: options);
    } finally {
      options.delete();
    }
    try {
      final inputShape = interpreter.getInputTensor(0).shape;
      if (inputShape.length != 4 ||
          inputShape.first != 1 ||
          inputShape[3] != 3) {
        throw StateError('Unsupported selfie model input shape: $inputShape');
      }
      final w = inputShape[2];
      final h = inputShape[1];
      final small = img.copyResize(
        image,
        width: w,
        height: h,
        interpolation: img.Interpolation.linear,
      );
      // MediaPipe ImageToTensorCalculator feeds the model RGB in [0, 1].
      // Feeding [-1, 1] here corrupts the person-mask predictions.
      final input = <List<List<List<double>>>>[
        List.generate(
            h,
            (y) => List.generate(w, (x) {
                  final px = small.getPixel(x, y);
                  return <double>[
                    normalizeMediaPipeChannel(px.rNormalized * 255),
                    normalizeMediaPipeChannel(px.gNormalized * 255),
                    normalizeMediaPipeChannel(px.bNormalized * 255),
                  ];
                })),
      ];
      final shape = interpreter.getOutputTensor(0).shape;
      if ((shape.length != 4 && shape.length != 3) || shape.first != 1) {
        throw StateError('Unsupported selfie model output shape: $shape');
      }
      final mh = shape[1];
      final mw = shape[2];
      final channels = shape.length == 4 ? shape[3] : 1;
      if (channels < 1 || channels > 2) {
        throw StateError('Unexpected segmentation channels: $channels');
      }
      final Object output = shape.length == 4
          ? [
              List.generate(
                mh,
                (_) => List.generate(
                  mw,
                  (_) => List<double>.filled(channels, 0),
                ),
              )
            ]
          : [List.generate(mh, (_) => List<double>.filled(mw, 0))];
      interpreter.run(input, output);
      final dynamic values = output;
      final result = Float32List(mw * mh);
      for (var y = 0; y < mh; y++) {
        for (var x = 0; x < mw; x++) {
          final double value = channels == 1
              ? (shape.length == 4
                  ? (values[0][y][x][0] as num).toDouble()
                  : (values[0][y][x] as num).toDouble())
              : (values[0][y][x][1] as num).toDouble();
          // Feather the hard edge; keep small uncertain areas manually editable.
          result[y * mw + x] = _foregroundConfidence(value);
        }
      }
      final alpha = resizeSoftMask(result, mw, mh, width, height);
      if (image.width == width && image.height == height) {
        refineSoftEdges(alpha, image);
      }
      return alpha;
    } finally {
      interpreter.close();
    }
  }

  static double _foregroundConfidence(double value) =>
      ((value - 0.12) / 0.76).clamp(0.0, 1.0).toDouble();

  /// Refine only the automatic mask. Sample across roughly one model
  /// pixel at editor resolution, favouring confident, similar-colour pixels.
  static void refineSoftEdges(Uint8List mask, img.Image source) {
    final width = source.width;
    final height = source.height;
    if (mask.length != width * height) {
      throw const FormatException('Mask size mismatch');
    }
    if (mask.isEmpty) return;
    final original = Uint8List.fromList(mask);
    final rx = (width / 256).round().clamp(2, 8);
    final ry = (height / 256).round().clamp(2, 8);
    const directions = [
      (-1, 0), (1, 0), (0, -1), (0, 1),
      (-1, -1), (1, -1), (-1, 1), (1, 1),
    ];
    final center = source.getPixel(0, 0);
    final neighbor = source.getPixel(0, 0);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = y * width + x;
        final value = original[i];
        if (value == 0 || value == 255) continue;
        source.getPixel(x, y, center);
        final r = center.rNormalized.toDouble();
        final g = center.gNormalized.toDouble();
        final b = center.bNormalized.toDouble();
        double sum = value * 3.0, weights = 3;
        for (var ring = 0; ring < 2; ring++) {
          for (final (dx, dy) in directions) {
            final nx = x + dx * (ring == 0 ? 1 : rx);
            final ny = y + dy * (ring == 0 ? 1 : ry);
            if (nx < 0 || nx >= width || ny < 0 || ny >= height) continue;
            final alpha = original[ny * width + nx];
            source.getPixel(nx, ny, neighbor);
            final dr = r - neighbor.rNormalized;
            final dg = g - neighbor.gNormalized;
            final db = b - neighbor.bNormalized;
            final distance = dr * dr + dg * dg + db * db;
            final certainty = (alpha - 127.5).abs() / 127.5;
            final weight = (0.25 + certainty * certainty) /
                ((1 + 65 * distance) * (ring == 0 ? 1 : 1.5));
            sum += alpha * weight;
            weights += weight;
          }
        }
        // Keep a soft transition for fine detail, but clear faint haze.
        final t = ((sum / weights - 10) / 235).clamp(0.0, 1.0);
        mask[i] = (255 * t * t * (3 - 2 * t)).round();
      }
    }
    _clearSpecks(mask, width, height, original);
  }

  // Eight-way connectivity preserves diagonal hair and thin straps. Only
  // discard tiny detached patches when a substantial subject is present.
  static void _clearSpecks(
    Uint8List mask,
    int width,
    int height,
    Uint8List visited,
  ) {
    final limit = mask.length ~/ 10000;
    if (limit == 0) return;
    var solid = 0;
    for (final value in mask) {
      if (value >= 192 && ++solid > limit * 10) break;
    }
    if (solid <= limit * 10) return;
    visited.fillRange(0, mask.length, 0);
    // Stop as soon as a patch is too large. Previously retained neighbours
    // also protect the remaining pixels of the same connected subject.
    final queue = Int32List(limit + 1);
    final span = math.sqrt(limit) * 2;
    for (var start = 0; start < mask.length; start++) {
      if (mask[start] == 0 || visited[start] != 0) continue;
      if (start >= width && visited[start - width] == 2) {
        visited[start] = 2;
        continue;
      }
      queue[0] = start;
      visited[start] = 1;
      var count = 1;
      var compact = true;
      final sx = start % width;
      final sy = start ~/ width;
      search:
      for (var head = 0; head < count; head++) {
        final index = queue[head];
        final x = index % width;
        final y = index ~/ width;
        if ((x - sx).abs() > span || y - sy > span) {
          compact = false;
          break;
        }
        final right = math.min(width - 1, x + 1);
        final bottom = math.min(height - 1, y + 1);
        for (var row = math.max(0, y - 1); row <= bottom; row++) {
          for (var col = math.max(0, x - 1); col <= right; col++) {
            final next = row * width + col;
            if (visited[next] == 2) {
              compact = false;
              break search;
            }
            if (mask[next] == 0 || visited[next] != 0) continue;
            visited[next] = 1;
            queue[count++] = next;
            if (count > limit) break search;
          }
        }
      }
      final remove = compact && count <= limit;
      for (var j = 0; j < count; j++) {
        if (remove) {
          mask[queue[j]] = 0;
        } else {
          visited[queue[j]] = 2;
        }
      }
    }
  }

  /// Bilinearly scale the foreground mask without mixing edge pixels with
  /// nonexistent neighbours. The output is a device-local 8-bit alpha mask.
  static Uint8List resizeSoftMask(
    Float32List source,
    int sourceWidth,
    int sourceHeight,
    int targetWidth,
    int targetHeight,
  ) {
    if (sourceWidth < 1 ||
        sourceHeight < 1 ||
        targetWidth < 1 ||
        targetHeight < 1 ||
        source.length != sourceWidth * sourceHeight) {
      throw const FormatException('Invalid segmentation mask dimensions');
    }
    final alpha = Uint8List(targetWidth * targetHeight);
    for (var y = 0; y < targetHeight; y++) {
      final fy = ((y + 0.5) * sourceHeight / targetHeight - 0.5)
          .clamp(0.0, (sourceHeight - 1).toDouble());
      final y0 = fy.floor();
      final y1 = math.min(y0 + 1, sourceHeight - 1);
      final dy = fy - y0;
      for (var x = 0; x < targetWidth; x++) {
        final fx = ((x + 0.5) * sourceWidth / targetWidth - 0.5)
            .clamp(0.0, (sourceWidth - 1).toDouble());
        final x0 = fx.floor();
        final x1 = math.min(x0 + 1, sourceWidth - 1);
        final dx = fx - x0;
        final top = source[y0 * sourceWidth + x0] * (1 - dx) +
            source[y0 * sourceWidth + x1] * dx;
        final bottom = source[y1 * sourceWidth + x0] * (1 - dx) +
            source[y1 * sourceWidth + x1] * dx;
        final value = top * (1 - dy) + bottom * dy;
        alpha[y * targetWidth + x] = (value.clamp(0.0, 1.0) * 255).round();
      }
    }
    return alpha;
  }

  /// Draw an anti-aliased circular manual brush into the alpha mask.
  /// Brush coordinates and radius are expressed in image pixels.
  static void brush(
    Uint8List alpha,
    int width,
    int height,
    double cx,
    double cy,
    double radius, {
    required bool erase,
  }) {
    final r = math.max(radius, 1.0);
    final x0 = (cx - r).floor().clamp(0, width - 1);
    final x1 = (cx + r).ceil().clamp(0, width - 1);
    final y0 = (cy - r).floor().clamp(0, height - 1);
    final y1 = (cy + r).ceil().clamp(0, height - 1);
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final dx = x + 0.5 - cx;
        final dy = y + 0.5 - cy;
        final distance = math.sqrt(dx * dx + dy * dy);
        final coverage = (r + 0.5 - distance).clamp(0.0, 1.0);
        if (coverage <= 0) continue;
        final i = y * width + x;
        alpha[i] = erase
            ? (alpha[i] * (1 - coverage)).round().clamp(0, 255)
            : (alpha[i] + (255 - alpha[i]) * coverage).round().clamp(0, 255);
      }
    }
  }
}

img.Image _decodeOriented(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Unsupported image format');
  final orientation = decoded.exif.imageIfd.orientation;
  return orientation == null || orientation == 1
      ? decoded
      : img.bakeOrientation(decoded);
}

img.Image _resizeForEditor(img.Image image, int maxLength) {
  final maxSide = math.max(image.width, image.height);
  if (maxSide <= maxLength) return image;
  return img.copyResize(
    image,
    width: math.max(1, (image.width * maxLength / maxSide).round()),
    height: math.max(1, (image.height * maxLength / maxSide).round()),
    interpolation: img.Interpolation.linear,
  );
}

FutureOr<img.Image> _decodePhoto(Uint8List bytes) {
  if (kIsWeb) return decodeBrowserPhoto(bytes);
  return _decodeOriented(bytes);
}

FutureOr<Uint8List> _encodePhoto(img.Image image, {required int level}) {
  if (kIsWeb) return encodeBrowserPhoto(image);
  return img.encodePng(image, level: level);
}

Future<Uint8List> _prepareImage(Uint8List bytes) async =>
    _encodePhoto(_resizeForEditor(await _decodePhoto(bytes), 1600), level: 1);

typedef PreparedCutout = ({
  Uint8List source,
  Uint8List preview,
  Uint8List brushPreview,
  Uint8List mask,
  int width,
  int height,
});

Future<PreparedCutout> _openCutout((Uint8List, Uint8List?) files) async {
  final original = _resizeForEditor(await _decodePhoto(files.$1), 1600);
  final source = await _encodePhoto(original, level: 1);
  final brushPreview = math.max(original.width, original.height) <= 480
      ? source
      : await _encodePhoto(_resizeForEditor(original, 480), level: 1);
  final count = original.width * original.height;
  final mask = Uint8List(count)..fillRange(0, count, 255);
  var preview = source;
  final applied = files.$2;
  if (applied != null) {
    final cutout = _resizeForEditor(await _decodePhoto(applied), 1600);
    if (cutout.width == original.width && cutout.height == original.height) {
      preview = await _encodePhoto(cutout, level: 1);
      for (var y = 0; y < original.height; y++) {
        for (var x = 0; x < original.width; x++) {
          final alpha = original.getPixel(x, y).aNormalized;
          if (alpha != 0) {
            mask[y * original.width + x] =
                (cutout.getPixel(x, y).aNormalized * 255 / alpha)
                    .round()
                    .clamp(0, 255);
          }
        }
      }
    }
  }
  return (
    source: source,
    preview: preview,
    brushPreview: brushPreview,
    mask: mask,
    width: original.width,
    height: original.height
  );
}

Future<Uint8List> _composeImage(List<Object> parts) async {
  final picture = await _decodePhoto(parts[0] as Uint8List);
  final alpha = parts[1] as Uint8List;
  if (alpha.length != picture.width * picture.height) {
    throw const FormatException('Mask size does not match image');
  }
  final pixels = _applyAlpha(picture, alpha, picture.width, picture.height);
  return _encodePhoto(pixels, level: 1);
}

Future<Uint8List> _composeCutout(
  (Uint8List, Uint8List, int, int, bool) input,
) async {
  final (bytes, alpha, width, height, preview) = input;
  if (width < 1 || height < 1 || alpha.length != width * height) {
    throw const FormatException('Invalid mask dimensions');
  }
  final picture = await _decodePhoto(bytes);
  return _encodePhoto(_applyAlpha(picture, alpha, width, height),
      level: preview ? 1 : 3);
}

img.Image _applyAlpha(
    img.Image picture, Uint8List mask, int width, int height) {
  // Reuse decoded storage for RGBA sources and preserve their color depth.
  final output = picture.numChannels == 4 && !picture.hasPalette
      ? picture
      : picture.convert(numChannels: 4);
  final resize = width != output.width || height != output.height;
  final x0 = Int32List(output.width);
  final x1 = Int32List(output.width);
  final weights = Float64List(output.width);
  if (resize) {
    for (var x = 0; x < output.width; x++) {
      final mapped =
          ((x + 0.5) * width / output.width - 0.5).clamp(0.0, width - 1.0);
      x0[x] = mapped.floor();
      x1[x] = math.min(x0[x] + 1, width - 1);
      weights[x] = mapped - x0[x];
    }
  }
  final cursor = output.getPixel(0, 0);
  for (var y = 0; y < output.height; y++) {
    if (!resize) {
      for (var x = 0; x < output.width; x++) {
        final pixel = output.getPixel(x, y, cursor);
        pixel.a = (pixel.a * mask[y * width + x] / 255).round();
      }
      continue;
    }
    final mapped =
        ((y + 0.5) * height / output.height - 0.5).clamp(0.0, height - 1.0);
    final row = mapped.floor();
    final topRow = row * width;
    final bottomRow = math.min(row + 1, height - 1) * width;
    final dy = mapped - row;
    for (var x = 0; x < output.width; x++) {
      final dx = weights[x];
      final top = mask[topRow + x0[x]] * (1 - dx) + mask[topRow + x1[x]] * dx;
      final bottom =
          mask[bottomRow + x0[x]] * (1 - dx) + mask[bottomRow + x1[x]] * dx;
      final alpha = top * (1 - dy) + bottom * dy;
      final pixel = output.getPixel(x, y, cursor);
      pixel.a = (pixel.a * alpha / 255).round();
    }
  }
  return output;
}
