import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:voting_pro/services/face_centering.dart';
import 'package:voting_pro/widgets/template_photo_viewport.dart';

class _Detector implements FaceCenteringDetector {
  _Detector(this.result);
  final Future<List<Rect>> result;
  final called = Completer<void>();

  @override
  Future<List<Rect>> detect(ui.Image image) {
    if (!called.isCompleted) called.complete();
    return result;
  }
}

void main() {
  test('largest valid face wins and ties prefer the centre', () {
    const largest = Rect.fromLTRB(.1, .1, .5, .5);
    expect(
      primaryFace([
        Rect.zero,
        const Rect.fromLTRB(2, 2, 3, 3),
        const Rect.fromLTRB(.7, .7, .8, .8),
        largest,
      ]),
      largest,
    );
    expect(
      primaryFace([
        const Rect.fromLTWH(0, 0, .25, .25),
        const Rect.fromLTWH(.375, .375, .25, .25),
      ]),
      const Rect.fromLTWH(.375, .375, .25, .25),
    );
    expect(primaryFace([Rect.zero]), isNull);
  });

  test('centres an off-centre face within existing crop limits', () {
    const window = Size(200, 200);
    const source = Size(400, 400);
    const face = Rect.fromLTRB(.15, .30, .35, .50);
    for (final fit in [BoxFit.contain, BoxFit.cover]) {
      final transform = PhotoViewportGeometry.faceTransform(
        viewportSize: window,
        sourceSize: source,
        face: face,
        fit: fit,
        minScale: 1,
        maxScale: 5,
      )!;
      final fitted = PhotoViewportGeometry.fittedImageSize(
        source,
        window,
        fit: fit,
      );
      final displacement = Offset(
        (face.center.dx - .5) * fitted.width * transform.scale,
        (face.center.dy - .5) * fitted.height * transform.scale,
      );
      final center =
          window.center(Offset.zero) + displacement + transform.offset;
      expect(center.dx, closeTo(100, .001));
      expect(center.dy, closeTo(100, .001));
      expect(transform.scale, inInclusiveRange(1, 3.5));
    }
  });

  test('extreme detections stay in manual zoom and pan ranges', () {
    for (final source in [const Size(120, 800), const Size(800, 120)]) {
      const viewport = Size(180, 230);
      final transform = PhotoViewportGeometry.faceTransform(
        viewportSize: viewport,
        sourceSize: source,
        face: const Rect.fromLTRB(.9, .9, 1, 1),
        fit: BoxFit.cover,
        minScale: 1,
        maxScale: 2,
      )!;
      expect(transform.scale, inInclusiveRange(1, 2));
      expect(
        transform.offset,
        PhotoViewportGeometry.clampOffset(
          viewportSize: viewport,
          sourceSize: source,
          scale: transform.scale,
          offset: transform.offset,
          fit: BoxFit.cover,
        ),
      );
    }
  });

  testWidgets('face centering preserves state when no face is found',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('face-center-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/portrait.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 160, height: 160)));
    var edits = 0;
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 200,
              height: 200,
              child: TemplatePhotoViewport(
                file: file,
                scale: 1.5,
                onTransform: (_, __) => edits++,
              ),
            ),
          ),
        ),
      );
      final state = tester.state<TemplatePhotoViewportState>(
        find.byType(TemplatePhotoViewport),
      );
      final result = await state.centerFace(
        _Detector(Future.value([])),
        canApply: () => true,
      );
      expect(result, FaceCenteringResult.noFace);
    });
    expect(edits, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('only the requested viewport publishes a new crop',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('face-two-sides-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/portrait.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 160, height: 160)));
    final changes = <bool>[];
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final side in [true, false])
                  SizedBox(
                    width: 200,
                    height: 200,
                    child: TemplatePhotoViewport(
                      key: ValueKey(side),
                      faceCenteringSide: side,
                      file: file,
                      onTransform: (_, __) => changes.add(side),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      final state = tester.state<TemplatePhotoViewportState>(
        find.byKey(const ValueKey(true)),
      );
      final detector = _Detector(
        Future.value([const Rect.fromLTRB(.15, .3, .35, .5)]),
      );
      expect(
        await state.centerFace(detector, canApply: () => true),
        FaceCenteringResult.centered,
      );
    });
    expect(changes, [true]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a delayed result cannot overwrite a replaced photo',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('face-replace-');
    addTearDown(() => directory.deleteSync(recursive: true));
    File photo(String name) => File('${directory.path}/$name.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 160, height: 160)));
    final first = photo('first');
    final second = photo('second');
    var edits = 0;
    Widget frame(File file) => MaterialApp(
          home: Center(
            child: SizedBox(
              width: 200,
              height: 200,
              child: TemplatePhotoViewport(
                file: file,
                onTransform: (_, __) => edits++,
              ),
            ),
          ),
        );
    await tester.runAsync(() async {
      final response = Completer<List<Rect>>();
      final detector = _Detector(response.future);
      await tester.pumpWidget(frame(first));
      final state = tester.state<TemplatePhotoViewportState>(
        find.byType(TemplatePhotoViewport),
      );
      final pending = state.centerFace(detector, canApply: () => true);
      await detector.called.future.timeout(const Duration(seconds: 8));
      await tester.pumpWidget(frame(second));
      response.complete([const Rect.fromLTRB(.1, .1, .3, .3)]);
      expect(await pending, FaceCenteringResult.canceled);
    });
    expect(edits, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('centering is one shot and keeps drag and pinch available',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('face-manual-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/portrait.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 160, height: 160)));
    final edits = <({double scale, Offset offset})>[];
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: SizedBox(
            width: 200,
            height: 200,
            child: TemplatePhotoViewport(
              file: file,
              onTransform: (scale, offset) =>
                  edits.add((scale: scale, offset: offset)),
            ),
          ),
        ),
      ));
      final state = tester.state<TemplatePhotoViewportState>(
        find.byType(TemplatePhotoViewport),
      );
      final detector = _Detector(
        Future.value([const Rect.fromLTRB(.15, .3, .35, .5)]),
      );
      expect(
        await state.centerFace(detector, canApply: () => true),
        FaceCenteringResult.centered,
      );
    });
    await tester.pump();
    final centered = edits.single;
    final focus = tester.getCenter(find.byType(TemplatePhotoViewport));
    final drag = await tester.startGesture(focus);
    await drag.moveBy(const Offset(-25, 0));
    await tester.pump();
    await drag.moveBy(const Offset(-25, 15));
    await drag.up();
    await tester.pump();
    expect(edits.last.offset, isNot(centered.offset));

    final beforePinch = edits.last.scale;
    final first = await tester.startGesture(focus - const Offset(35, 0));
    final second = await tester.startGesture(focus + const Offset(35, 0));
    await first.moveBy(const Offset(15, 0));
    await second.moveBy(const Offset(-15, 0));
    await tester.pump();
    await first.moveBy(const Offset(8, 0));
    await second.moveBy(const Offset(-8, 0));
    await first.up();
    await second.up();
    await tester.pump();
    expect(edits.last.scale, lessThan(beforePinch));
    final count = edits.length;
    await tester.pump(const Duration(seconds: 2));
    expect(edits.length, count);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('touch or deadline cancels a late centering result',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('face-deadline-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/portrait.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 160, height: 160)));
    var edits = 0;
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: SizedBox(
            width: 200,
            height: 200,
            child: TemplatePhotoViewport(
              file: file,
              onTransform: (_, __) => edits++,
            ),
          ),
        ),
      ));
      final state = tester.state<TemplatePhotoViewportState>(
        find.byType(TemplatePhotoViewport),
      );
      const face = Rect.fromLTRB(.15, .3, .35, .5);
      final response = Completer<List<Rect>>();
      final detector = _Detector(response.future);
      final pending = state.centerFace(detector, canApply: () => true);
      await detector.called.future.timeout(const Duration(seconds: 4));
      final pointer = await tester.startGesture(
        tester.getCenter(find.byType(TemplatePhotoViewport)),
      );
      response.complete([face]);
      expect(await pending, FaceCenteringResult.canceled);
      await pointer.up();

      final lateResponse = Completer<List<Rect>>();
      final lateDetector = _Detector(lateResponse.future);
      final slow = state.centerFace(
        lateDetector,
        canApply: () => true,
        timeBudget: const Duration(milliseconds: 80),
      );
      await lateDetector.called.future.timeout(const Duration(seconds: 4));
      expect(await slow, isNot(FaceCenteringResult.centered));
      lateResponse.complete([face]);
      await Future<void>.delayed(Duration.zero);
    });
    expect(edits, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
