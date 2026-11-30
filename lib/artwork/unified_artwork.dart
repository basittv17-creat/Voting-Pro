import 'dart:io' show gzip;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'chrome_letter_a.dart';
import 'tagra_candidates/tagra_vector_painter.dart';

const unifiedArtworkEnabled = bool.fromEnvironment('VOTING_PRO_DART_TEST');
final _packed = <String, Uint8List>{};
final _drawings = <String, _Paths>{};

Future<void> loadUnifiedArtwork() async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final paths = manifest.listAssets().where((p) => p.startsWith('assets/dart_paths/'));
  await Future.wait(paths.map((path) async {
    final bytes = await rootBundle.load(path);
    _packed[path.split('/').last.replaceFirst('.path.gz', '.png')] =
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
  }));
  if (_packed.length != 41) throw StateError('Incomplete Dart artwork bundle');
}

class _Paths extends CustomPainter {
  _Paths(Uint8List packed) {
    final data = ByteData.sublistView(Uint8List.fromList(gzip.decode(packed)));
    var pos = 0;
    int short() { final n = data.getInt16(pos, Endian.little); pos += 2; return n; }
    int word() { final n = data.getUint32(pos, Endian.little); pos += 4; return n; }
    double coordinate() => short() / 10;
    dimensions = Size(short().toDouble(), short().toDouble());
    final count = word();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final color = Color(word());
      final path = Path();
      while (true) {
        final op = data.getUint8(pos++);
        if (op == 0) break;
        switch (op) {
          case 77: path.moveTo(coordinate(), coordinate()); break;
          case 76: path.lineTo(coordinate(), coordinate()); break;
          case 67: path.cubicTo(coordinate(), coordinate(), coordinate(), coordinate(), coordinate(), coordinate()); break;
          case 90: path.close(); break;
          default: throw FormatException('Unknown artwork path command $op');
        }
      }
      canvas.drawPath(path, paint..color = color);
    }
    picture = recorder.endRecording();
    if (pos != data.lengthInBytes) throw const FormatException('Unexpected path data');
  }
  late final Size dimensions;
  late final ui.Picture picture;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / dimensions.width, size.height / dimensions.height);
    canvas.drawPicture(picture);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Paths oldDelegate) => oldDelegate != this;
}

Widget decorativeArtwork(String asset, {BoxFit fit = BoxFit.contain, double? width,
    double? height, bool gaplessPlayback = false, FilterQuality filterQuality = FilterQuality.medium,
    ImageErrorWidgetBuilder? errorBuilder}) {
  if (!unifiedArtworkEnabled) {
    return Image.asset(asset, fit: fit, width: width, height: height,
        gaplessPlayback: gaplessPlayback, filterQuality: filterQuality, errorBuilder: errorBuilder);
  }
  final name = asset.split('/').last;
  final tagra = tagraVectorCandidates[name];
  late final Size dimensions;
  late final CustomPainter painter;
  if (tagra != null) {
    dimensions = Size(tagra.width.toDouble(), tagra.height.toDouble());
    painter = TagraVectorPainter(tagra);
  } else if (name == 'A_Style_06.png') {
    dimensions = const Size(291, 209);
    painter = const ChromeLetterA();
  } else {
    final drawing = _drawings.putIfAbsent(name, () => _Paths(_packed[name]!));
    dimensions = drawing.dimensions;
    painter = drawing;
  }
  return SizedBox(width: width, height: height, child: FittedBox(
    fit: fit, clipBehavior: Clip.hardEdge,
    child: CustomPaint(size: dimensions, painter: painter),
  ));
}
