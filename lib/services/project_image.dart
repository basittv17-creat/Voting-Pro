import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

final _browserImages = Expando<MemoryImage>();

ImageProvider<Object> _provider(File file) {
  if (!kIsWeb) return FileImage(file);
  return _browserImages[file] ??= MemoryImage(file.readAsBytesSync());
}

ImageProvider<Object> projectImageProvider(File file) => _provider(file);

Image projectImage(
  File file, {
  Key? key,
  required BoxFit fit,
  double? width,
  double? height,
  FilterQuality filterQuality = FilterQuality.medium,
  bool gaplessPlayback = false,
  ImageErrorWidgetBuilder? errorBuilder,
}) =>
    Image(
      key: key,
      image: projectImageProvider(file),
      fit: fit,
      width: width,
      height: height,
      filterQuality: filterQuality,
      gaplessPlayback: gaplessPlayback,
      errorBuilder: errorBuilder,
    );
