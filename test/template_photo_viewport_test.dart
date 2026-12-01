import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:voting_pro/widgets/template_photo_viewport.dart';

void main() {
  group('PhotoViewportGeometry', () {
    test('zooming back out clears stale pan offsets', () {
      final offset = PhotoViewportGeometry.clampOffset(
        viewportSize: const Size(200, 200),
        sourceSize: const Size(400, 200),
        scale: 1,
        offset: const Offset(90, -70),
      );
      expect(offset, Offset.zero);
    });

    test('pan clamps to actual contain-fit overflow', () {
      const viewport = Size(200, 200);
      expect(
        PhotoViewportGeometry.fittedImageSize(const Size(400, 200), viewport),
        const Size(200, 100),
      );
      final offset = PhotoViewportGeometry.clampOffset(
        viewportSize: viewport,
        sourceSize: const Size(400, 200),
        scale: 2,
        offset: const Offset(500, 500),
      );
      expect(offset, const Offset(100, 0));
    });

    test('portrait image only pans vertically inside a landscape window', () {
      final offset = PhotoViewportGeometry.clampOffset(
        viewportSize: const Size(200, 100),
        sourceSize: const Size(200, 400),
        scale: 2,
        offset: const Offset(80, -500),
      );
      expect(offset.dx, 0);
      expect(offset.dy, -50);
    });

    test('pinch zoom preserves the focal image point', () {
      final offset = PhotoViewportGeometry.anchoredOffset(
        viewportSize: const Size(200, 200),
        startScale: 1,
        startOffset: Offset.zero,
        startFocalPoint: const Offset(150, 100),
        currentFocalPoint: const Offset(150, 100),
        nextScale: 2,
      );
      expect(offset, const Offset(-50, 0));
    });
  });

  testWidgets('photo viewport uses contain fit and renders without errors',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('photo-viewport-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final bitmap = img.Image(width: 80, height: 160, numChannels: 4);
    for (final pixel in bitmap) {
      pixel
        ..r = 220
        ..g = 80
        ..b = 40
        ..a = 255;
    }
    final file = File('${directory.path}/portrait.png')
      ..writeAsBytesSync(img.encodePng(bitmap));
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 200,
          height: 120,
          child: TemplatePhotoViewport(
            file: file,
            scale: 1,
            offset: const Offset(70, -90),
            interactive: false,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.widget<Image>(find.byType(Image).first).fit, BoxFit.contain);
    expect(tester.getSize(find.byType(TemplatePhotoViewport)),
        const Size(200, 120));
    expect(tester.takeException(), isNull);
  });
  testWidgets('fifty viewport switches release their image handles',
      (tester) async {
    final first = File('test/goldens/premium_vs_artwork.png');
    final second = File('assets/app_icon.png');
    final sample = await tester.runAsync(() async {
      final provider = FileImage(first);
      final stream = provider.resolve(ImageConfiguration.empty);
      final result = Completer<ImageInfo>();
      final listener = ImageStreamListener((info, _) {
        if (result.isCompleted) {
          info.dispose();
        } else {
          result.complete(info);
        }
      });
      stream.addListener(listener);
      try {
        return await result.future;
      } finally {
        stream.removeListener(listener);
      }
    });
    final image = sample!;
    addTearDown(image.dispose);
    final baseline = image.image.debugGetOpenHandleStackTraces()!.length;
    for (var i = 0; i < 50; i++) {
      await tester.pumpWidget(MaterialApp(
          home: TemplatePhotoViewport(
              key: ValueKey(i ~/ 2), file: i.isEven ? first : second)));
      await tester.pump();
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(image.image.debugGetOpenHandleStackTraces()!.length,
        lessThanOrEqualTo(baseline));
  });
}
