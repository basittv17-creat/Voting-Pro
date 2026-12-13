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

  /// Smooth only uncertain model edges. Neighbours across a strong RGB
  /// boundary have little influence on the hair or clothing pixel being refined.
  static void refineSoftEdges(Uint8List mask, img.Image source) {
    final width = source.width;
    final height = source.height;
    if (mask.length != width * height)
      throw const FormatException('Mask size mismatch');
    final original = Uint8List.fromList(mask);
    for (var y = 1; y < height - 1; y++) {
      for (var x = 1; x < width - 1; x++) {
        final i = y * width + x;
        final value = original[i];
        if (value < 8 || value > 247) continue;
        final center = source.getPixel(x, y);
        double sum = value * 4.0, weights = 4;
        for (final (dx, dy) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
          final neighbor = source.getPixel(x + dx, y + dy);
          final distance = (center.r - neighbor.r).abs() +
              (center.g - neighbor.g).abs() +
              (center.b - neighbor.b).abs();
          final weight = 1 / (1 + distance / 24);
          sum += original[i + dy * width + dx] * weight;
          weights += weight;
        }
        mask[i] = (sum / weights).round();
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
