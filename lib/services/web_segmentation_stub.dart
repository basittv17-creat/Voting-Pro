import 'dart:typed_data';

import 'package:image/image.dart' as img;

Future<Float32List> segmentPhotoOnWeb(Uint8List model, Uint8List photo) =>
    throw UnsupportedError('Web segmentation requires a browser.');

Future<img.Image> decodeBrowserPhoto(Uint8List bytes) =>
    throw UnsupportedError('Browser image decoding requires a browser.');

Future<Uint8List> encodeBrowserPhoto(img.Image image) =>
    throw UnsupportedError('Browser image encoding requires a browser.');
