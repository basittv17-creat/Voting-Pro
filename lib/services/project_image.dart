import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

final _browserImages = Expando<MemoryImage>();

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
      image: kIsWeb
          ? (_browserImages[file] ??= MemoryImage(file.readAsBytesSync()))
          : FileImage(file),
      fit: fit,
      width: width,
      height: height,
      filterQuality: filterQuality,
      gaplessPlayback: gaplessPlayback,
      errorBuilder: errorBuilder,
    );
