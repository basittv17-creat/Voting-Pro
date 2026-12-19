import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:voting_pro/widgets/template_photo_viewport.dart';

void main() {
  group('PhotoViewportGeometry', () {
    test('cover pans to both edges without exposing empty space', () {
      for (final sign in [-1.0, 1.0]) {
        final offset = PhotoViewportGeometry.clampOffset(
          viewportSize: const Size(200, 120),
          sourceSize: const Size(80, 160),
          scale: 1,
          offset: Offset(500 * sign, 500 * sign),
          fit: BoxFit.cover,
        );
        expect(offset, Offset(0, 140 * sign));
      }
    });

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

    test('zoom below fit permits safe movement in both axes', () {
      const viewport = Size(200, 200);
      const source = Size(100, 200);
      final position = PhotoViewportGeometry.clampOffset(
        viewportSize: viewport,
        sourceSize: source,
        scale: 0.5,
        offset: const Offset(1000, -1000),
      );
      expect(position, const Offset(75, -50));
      final visible = Alignment.center
          .inscribe(
            PhotoViewportGeometry.fittedImageSize(source, viewport) * 0.5,
            Offset.zero & viewport,
          )
          .shift(position);
      expect(visible.left, greaterThanOrEqualTo(0));
      expect(visible.right, lessThanOrEqualTo(viewport.width));
      expect(visible.top, greaterThanOrEqualTo(0));
      expect(visible.bottom, lessThanOrEqualTo(viewport.height));
    });

    test('all zoomed edges remain reachable by panning', () {
      for (final source in [
        const Size(100, 400),
        const Size(400, 100),
        const Size(200, 200),
      ]) {
        const viewport = Size(200, 200);
        const scale = 5.0;
        final fitted =
            PhotoViewportGeometry.fittedImageSize(source, viewport) * scale;
        for (final sign in [-1.0, 1.0]) {
          final pan = PhotoViewportGeometry.clampOffset(
            viewportSize: viewport,
            sourceSize: source,
            scale: scale,
            offset: Offset(sign * 10000, sign * 10000),
          );
          final rect = Alignment.center
              .inscribe(fitted, Offset.zero & viewport)
              .shift(pan);
          if (fitted.width > viewport.width) {
            expect(sign > 0 ? rect.left : rect.right,
                sign > 0 ? 0 : viewport.width);
          }
          if (fitted.height > viewport.height) {
            expect(sign > 0 ? rect.top : rect.bottom,
                sign > 0 ? 0 : viewport.height);
          }
        }
      }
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

  testWidgets('photo viewport covers the full frame without distortion',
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
    expect(tester.widget<Image>(find.byType(Image).first).fit, BoxFit.cover);
    expect(tester.getSize(find.byType(TemplatePhotoViewport)),
        const Size(200, 120));
    expect(tester.takeException(), isNull);
  });
  testWidgets('unzoomed images use the unobstructed aperture', (tester) async {
    final directory = Directory.systemTemp.createTempSync('photo-safe-fit-');
    addTearDown(() => directory.deleteSync(recursive: true));

    for (final size in [
      const Size(60, 200),
      const Size(200, 60),
      const Size(100, 100),
    ]) {
      final file = File('${directory.path}/${size.width}-${size.height}.png')
        ..writeAsBytesSync(
          img.encodePng(
            img.Image(width: size.width.toInt(), height: size.height.toInt()),
          ),
        );
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 240,
              height: 220,
              child: TemplatePhotoViewport(
                file: file,
                fullBleed: false,
                photoInsets: const EdgeInsets.fromLTRB(20, 30, 40, 50),
                offset: const Offset(100, -100),
                interactive: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final viewport = tester.getRect(find.byType(TemplatePhotoViewport));
      final image = find.byType(Image);
      expect(tester.widget<Image>(image).fit, BoxFit.contain);
      expect(
        tester.getRect(image),
        Rect.fromLTWH(viewport.left + 20, viewport.top + 30, 180, 140),
      );
      final fitted = PhotoViewportGeometry.fittedImageSize(
        size,
        const Size(180, 140),
      );
      expect(fitted.width, lessThanOrEqualTo(180));
      expect(fitted.height, lessThanOrEqualTo(140));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('extreme aspect ratios never allow panning through empty space', () {
    const viewport = Size(320, 180);
    final offset = PhotoViewportGeometry.clampOffset(
      viewportSize: viewport,
      sourceSize: const Size(100, 4000),
      scale: 5,
      offset: const Offset(900, -900),
    );
    expect(offset.dx, 0);
    expect(offset.dy, -360);
    expect(
      PhotoViewportGeometry.clampOffset(
        viewportSize: viewport,
        sourceSize: const Size(100, 4000),
        scale: 1,
        offset: offset,
      ),
      Offset.zero,
    );
  });

  testWidgets(
    'interactive zoom updates locally without rebuilding the parent',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync('photo-zoom-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/photo.png')
        ..writeAsBytesSync(img.encodePng(
          img.Image(width: 160, height: 120, numChannels: 4),
        ));

      var parentBuilds = 0;
      final scales = <double>[];
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) {
            parentBuilds++;
            return Center(
              child: SizedBox(
                width: 200,
                height: 120,
                child: TemplatePhotoViewport(
                  file: file,
                  scale: 1,
                  interactive: true,
                  onTransform: (scale, offset) => scales.add(scale),
                ),
              ),
            );
          },
        ),
      ));
      await tester.pumpAndSettle();
      final buildsBeforeGesture = parentBuilds;
      final bounds = tester.getRect(find.byType(TemplatePhotoViewport));
      final first = await tester.startGesture(
        Offset(bounds.center.dx - 20, bounds.center.dy),
        pointer: 1,
      );
      final second = await tester.startGesture(
        Offset(bounds.center.dx + 20, bounds.center.dy),
        pointer: 2,
      );
      await first.moveTo(Offset(bounds.center.dx - 40, bounds.center.dy));
      await second.moveTo(Offset(bounds.center.dx + 40, bounds.center.dy));
      await tester.pump();
      expect(scales, isNotEmpty);
      expect(scales.last, greaterThan(1));
      expect(parentBuilds, buildsBeforeGesture);
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('releases image stream listeners across 50 source replacements',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('photo-stream-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final files = <File>[];
    for (var i = 0; i < 50; i++) {
      final image = img.Image(width: 24 + i, height: 48 + i, numChannels: 4);
      final file = File('${directory.path}/photo-$i.png')
        ..writeAsBytesSync(img.encodePng(image));
      files.add(file);
    }

    var current = files.first;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return SizedBox(
            width: 200,
            height: 120,
            child: TemplatePhotoViewport(
              file: current,
              scale: 1,
              interactive: false,
            ),
          );
        },
      ),
    ));
    await tester.pumpAndSettle();

    for (final file in files.skip(1)) {
      update(() => current = file);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
