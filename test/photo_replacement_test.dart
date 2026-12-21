import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/app_language.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/services/face_centering.dart';
import 'package:voting_pro/widgets/template_photo_viewport.dart';

class _Gallery extends ImagePickerPlatform {
  XFile? nextImage;
  Future<XFile?>? pendingImage;
  bool failRecovery = false;

  @override
  Future<LostDataResponse> getLostData() async {
    if (failRecovery) throw StateError('Recovery unavailable');
    return LostDataResponse.empty();
  }

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    expect(source, ImageSource.gallery);
    return pendingImage ?? Future.value(nextImage);
  }
}

class _TestProjectDirectory extends PathProviderPlatform {
  _TestProjectDirectory(this.directory);
  final Directory directory;

  @override
  Future<String?> getApplicationSupportPath() async => directory.path;
}

class _FaceDetector implements FaceCenteringDetector {
  int calls = 0;

  @override
  Future<List<Rect>> detect(ui.Image image) async {
    calls++;
    return [const Rect.fromLTRB(.2, .25, .4, .45)];
  }
}

void main() {
  testWidgets('Gallery recovery only reports failures with a pending side',
      (tester) async {
    final originalPicker = ImagePickerPlatform.instance;
    final gallery = _Gallery()..failRecovery = true;
    ImagePickerPlatform.instance = gallery;
    addTearDown(() => ImagePickerPlatform.instance = originalPicker);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    final dynamic editor = tester.state(find.byType(Editor));
    const pendingKey = 'voting_pro_pending_gallery_side';
    final prefs = await SharedPreferences.getInstance();
    await (editor.recoverGalleryPhoto() as Future<void>);
    await tester.pumpAndSettle();
    expect(find.text('Could not select the photo.'), findsNothing);
    await prefs.setString(pendingKey, 'a');
    await (editor.recoverGalleryPhoto() as Future<void>);
    await tester.pumpAndSettle();
    expect(find.text('Could not select the photo.'), findsOneWidget);
    expect(prefs.getString(pendingKey), isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Replacing Photo A preserves Photo B and its drag offset', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('voting-photos-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final gallery = _Gallery();
    final originalPicker = ImagePickerPlatform.instance;
    final originalDirectories = PathProviderPlatform.instance;
    ImagePickerPlatform.instance = gallery;
    PathProviderPlatform.instance = _TestProjectDirectory(directory);
    addTearDown(() {
      ImagePickerPlatform.instance = originalPicker;
      PathProviderPlatform.instance = originalDirectories;
    });
    SharedPreferences.setMockInitialValues({});

    XFile makePhoto(String name, int width, int height) {
      final file = File('${directory.path}/$name.png');
      file.writeAsBytesSync(
        img.encodePng(img.Image(width: width, height: height)),
      );
      return XFile(file.path);
    }

    final originalA = makePhoto('first-a', 20, 12);
    final originalB = makePhoto('first-b', 20, 12);
    final replacement = makePhoto('replacement-a', 24, 16);
    final replacementB = makePhoto('replacement-b', 16, 24);

    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    final editor = tester.state(find.byType(Editor)) as dynamic;
    final normal = find.byKey(const PageStorageKey('main-toolbar'));
    final tools = find.byKey(const ValueKey('photo-toolbar'));
    final bounds = tester.getRect(normal);

    Future<void> pick(XFile file, {required bool sideA}) async {
      gallery.nextImage = file;
      await tester.runAsync(() async {
        await (editor.pick(sideA) as Future<void>);
        await tester.pump();
      });
      await tester.pumpAndSettle();
    }

    Finder viewport(String side) =>
        find.byKey(ValueKey('editor-photo-viewport-$side'));
    Finder photo(String side) =>
        find.descendant(of: viewport(side), matching: find.byType(Image));
    String path(Finder finder) =>
        (tester.widget<Image>(finder).image as FileImage).file.path;

    await pick(originalA, sideA: true);
    await pick(originalB, sideA: false);
    final photoA = photo('A');
    final photoB = photo('B');
    final originalPathA = path(photoA);
    final originalPathB = path(photoB);
    // The default VS overlay must not steal a strip of either portrait.
    // The name strip must not cover the bottom of the fitted photo.
    for (final side in ['A', 'B']) {
      final widget = tester.widget<TemplatePhotoViewport>(viewport(side));
      expect(widget.photoInsets.left, 4);
      expect(widget.photoInsets.right, 4);
      expect(widget.scale, 1);
      expect(widget.offset, Offset.zero);
      expect(tester.widget<Image>(photo(side)).fit, BoxFit.contain);
      final name = find.byKey(ValueKey('photo-name-strip-$side'));
      expect(
        tester.getRect(photo(side)).bottom,
        lessThanOrEqualTo(tester.getRect(name).top - 3.9),
      );
    }
    final zoomIn = find.text('Zoom In');
    await tester.ensureVisible(zoomIn);
    for (var step = 0; step < 5; step++) {
      await tester.tap(zoomIn);
      await tester.pump();
    }
    final originalPositionB = tester.getTopLeft(photoB);
    final drag = await tester.startGesture(tester.getCenter(photoB));
    await drag.moveBy(const Offset(23, 0));
    await tester.pump();
    await drag.moveBy(const Offset(23, 0));
    await drag.up();
    await tester.pumpAndSettle();
    final draggedPositionB = tester.getTopLeft(photoB);
    expect(draggedPositionB.dx, greaterThan(originalPositionB.dx));
    await pick(replacement, sideA: true);

    expect(path(photoA), isNot(originalPathA));
    expect(path(photoB), originalPathB);
    expect(tester.getTopLeft(photoB), draggedPositionB);
    expect(normal, findsNothing);
    expect(tester.getRect(tools), bounds);
    expect(find.byKey(const ValueKey('photo-selection-A')), findsOneWidget);
    expect(find.byKey(const ValueKey('photo-selection-B')), findsNothing);
    final keptA = path(photoA);
    gallery.nextImage = null;
    await tester.runAsync(() => editor.pick(false) as Future<void>);
    await tester.pumpAndSettle();
    expect(path(photoB), originalPathB);
    await pick(replacementB, sideA: false);
    expect(path(photoA), keptA);
    expect(path(photoB), isNot(originalPathB));
    expect(find.byKey(const ValueKey('photo-selection-B')), findsOneWidget);
    // Gallery import retains the original bytes rather than baking a crop.
    expect(File(path(photoA)).readAsBytesSync(),
        orderedEquals(File(replacement.path).readAsBytesSync()));
    expect(File(path(photoB)).readAsBytesSync(),
        orderedEquals(File(replacementB.path).readAsBytesSync()));
    final zoomOut = find.text('Zoom Out');
    await tester.ensureVisible(zoomOut);
    await tester.tap(zoomOut);
    await tester.pumpAndSettle();
    expect(
        tester.widget<TemplatePhotoViewport>(viewport('B')).scale, lessThan(1));
    final fitPhoto = find.text('Fit Photo');
    await tester.ensureVisible(fitPhoto);
    await tester.tap(fitPhoto);
    await tester.pumpAndSettle();
    expect(tester.widget<TemplatePhotoViewport>(viewport('B')).scale, 1);
    expect(tester.widget<TemplatePhotoViewport>(viewport('B')).offset,
        Offset.zero);
    Future<Uint8List> exportPoster() async {
      final result = await tester.runAsync(() async {
        final capture =
            editor.capturePosterWithoutControls() as Future<Uint8List?>;
        await tester.pump();
        return capture.timeout(const Duration(seconds: 8));
      });
      await tester.pumpAndSettle();
      return result!;
    }

    // Wait for decoded pixels, not just a settled synthetic frame, so the
    // first export cannot race the replacement photo's asynchronous decode.
    bool decoded(Finder photo) => tester
        .widgetList<RawImage>(
          find.descendant(of: photo, matching: find.byType(RawImage)),
        )
        .any((raw) => raw.image != null);
    await tester.runAsync(() async {
      for (var i = 0; i < 100 && (!decoded(photoA) || !decoded(photoB)); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    expect(decoded(photoA) && decoded(photoB), isTrue);
    final selectedExport = await exportPoster();
    expect(find.byKey(const ValueKey('photo-selection-B')), findsOneWidget);
    final back = find.descendant(of: tools, matching: find.text('Back'));
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(tools, findsNothing);
    expect(tester.getRect(normal), bounds);
    expect(await exportPoster(), orderedEquals(selectedExport));
    addTearDown(() => AppLanguage.current = 'en');
    for (final language in ['en', 'ur']) {
      AppLanguage.current = language;
      for (final width in [320.0, 360.0, 393.0, 412.0]) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpAndSettle();
        final mainBounds = tester.getRect(normal);
        await tester.tap(photoB);
        await tester.pumpAndSettle();
        expect(tester.getRect(tools), mainBounds);
        final fixedBack = find.descendant(
          of: tools,
          matching: find.text(AppLanguage.tr('Back')),
        );
        final backPosition = tester.getRect(fixedBack);
        final row = find.byKey(const ValueKey('photo-tool-scroll'));
        expect(backPosition.right, lessThan(tester.getRect(row).left));
        for (final title in [
          'Replace Photo',
          'Zoom In',
          'Zoom Out',
          'Remove Background',
          'Backgrounds',
        ]) {
          final action = find.descendant(
            of: row,
            matching: find.text(AppLanguage.tr(title)),
          );
          expect(action, findsOneWidget);
          await tester.ensureVisible(action);
          await tester.pumpAndSettle();
          expect(
            tester.getRect(row).contains(tester.getCenter(action)),
            isTrue,
          );
          expect(tester.getRect(fixedBack), backPosition);
        }
        await tester.tap(fixedBack);
        await tester.pumpAndSettle();
      }
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'An earlier gallery request cannot overwrite a newer choice for the same side',
      (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('voting-picker-');
    final originalPicker = ImagePickerPlatform.instance;
    final originalDirectories = PathProviderPlatform.instance;
    final gallery = _Gallery();
    ImagePickerPlatform.instance = gallery;
    PathProviderPlatform.instance = _TestProjectDirectory(directory);
    addTearDown(() {
      ImagePickerPlatform.instance = originalPicker;
      PathProviderPlatform.instance = originalDirectories;
      directory.deleteSync(recursive: true);
    });
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    await tester.pumpAndSettle();
    final dynamic editor = tester.state(find.byType(Editor));

    final stale = File('${directory.path}/stale.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 12, height: 10)));
    final latest = File('${directory.path}/latest.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 18, height: 10)));
    await tester.runAsync(() async {
      final slow = Completer<XFile?>();
      gallery.pendingImage = slow.future;
      final earlier = editor.pick(true) as Future<void>;
      gallery.pendingImage = null;
      gallery.nextImage = XFile(latest.path);
      await (editor.pick(true) as Future<void>);
      final kept = (editor.a as File).path;

      slow.complete(XFile(stale.path));
      await earlier;
      expect((editor.a as File).path, kept);
    });
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('new gallery photo gets one silent automatic crop',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('auto-face-pick-');
    final originalPicker = ImagePickerPlatform.instance;
    final originalDirectories = PathProviderPlatform.instance;
    final gallery = _Gallery();
    final detector = _FaceDetector();
    ImagePickerPlatform.instance = gallery;
    PathProviderPlatform.instance = _TestProjectDirectory(directory);
    addTearDown(() {
      ImagePickerPlatform.instance = originalPicker;
      PathProviderPlatform.instance = originalDirectories;
      directory.deleteSync(recursive: true);
    });
    SharedPreferences.setMockInitialValues({});
    final file = File('${directory.path}/new.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 160, height: 160)));
    gallery.nextImage = XFile(file.path);
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(home: Editor(faceDetector: detector)),
      );
      final dynamic editor = tester.state(find.byType(Editor));
      await (editor.projectRestoreFuture as Future<void>).timeout(
        const Duration(seconds: 8),
      );
      await (editor.pick(true) as Future<void>);
      await tester.pump();
      // The image codec and the editor's frame callbacks run in different
      // test zones. Keep pumping while real image I/O completes.
      for (var i = 0; i < 100 && detector.calls == 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
      expect(detector.calls, 1);
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
    });
    await tester.pumpAndSettle();
    final a = find.byKey(const ValueKey('editor-photo-viewport-A'));
    expect(tester.widget<TemplatePhotoViewport>(a).scale, greaterThan(1));
    expect(detector.calls, 1);
    expect(find.text('Centering face…'), findsNothing);
    expect(find.text('Face centered'), findsNothing);
    final fit = find.text('Fit Photo');
    await tester.ensureVisible(fit);
    await tester.tap(fit);
    await tester.pumpAndSettle();
    expect(tester.widget<TemplatePhotoViewport>(a).scale, 1);
    expect(detector.calls, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
