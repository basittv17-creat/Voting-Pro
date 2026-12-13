import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'package:web/web.dart' as web;

@JS('votingProSegmentPhoto')
external JSPromise<JSFloat32Array> _segmentPhoto(
    JSUint8Array model, JSUint8Array photo);

Future<void>? _module;

Future<void> _loadModule() async {
  final script = web.document.createElement('script') as web.HTMLScriptElement;
  final loaded = Completer<void>();
  script
    ..type = 'module'
    ..src = Uri.parse(web.document.baseURI)
        .resolve('segmentation/segmenter.mjs')
        .toString()
    ..onload = ((web.Event _) => loaded.complete()).toJS
    ..onerror = ((web.Event _) => loaded.completeError(
        StateError('Could not load the bundled segmentation runtime'))).toJS;
  web.document.head!.append(script);
  try {
    await loaded.future.timeout(const Duration(seconds: 30));
  } finally {
    script.remove();
  }
}

Future<Float32List> segmentPhotoOnWeb(Uint8List model, Uint8List photo) async {
  try {
    await (_module ??= _loadModule());
  } catch (_) {
    _module = null;
    rethrow;
  }
  final confidence = await _segmentPhoto(model.toJS, photo.toJS).toDart;
  return confidence.toDart;
}

Future<img.Image> decodeBrowserPhoto(Uint8List bytes) async {
  final blob = web.Blob([bytes.toJS].toJS);
  final bitmap = await web.window.createImageBitmap(blob).toDart;
  try {
    final canvas = web.OffscreenCanvas(bitmap.width, bitmap.height);
    final context =
        canvas.getContext('2d') as web.OffscreenCanvasRenderingContext2D;
    context.drawImage(bitmap, 0, 0);
    final data =
        context.getImageData(0, 0, bitmap.width, bitmap.height).data.toDart;
    return img.Image.fromBytes(
      width: bitmap.width,
      height: bitmap.height,
      bytes: data.buffer,
      bytesOffset: data.offsetInBytes,
      order: img.ChannelOrder.rgba,
    );
  } finally {
    bitmap.close();
  }
}

Future<Uint8List> encodeBrowserPhoto(img.Image image) async {
  final canvas = web.OffscreenCanvas(image.width, image.height);
  final context =
      canvas.getContext('2d') as web.OffscreenCanvasRenderingContext2D;
  final bytes = image.getBytes(order: img.ChannelOrder.rgba);
  final clampedBytes =
      bytes.buffer.asUint8ClampedList(bytes.offsetInBytes, bytes.length);
  context.putImageData(
    web.ImageData(clampedBytes.toJS, image.width, image.height.toJS),
    0,
    0,
  );
  final blob = await canvas.convertToBlob().toDart;
  return (await blob.arrayBuffer().toDart).toDart.asUint8List();
}
