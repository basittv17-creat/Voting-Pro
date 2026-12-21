import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voting_pro/main.dart' as voting_pro;
import 'package:voting_pro/widgets/bg_remover_page.dart';
import 'package:voting_pro/widgets/king_number_one_template.dart';
import 'package:voting_pro/widgets/photo_scene.dart';
import 'package:voting_pro/widgets/photo_background_settings.dart';
import 'package:voting_pro/widgets/template_photo_viewport.dart';

class _PhotoLayoutGallery extends ImagePickerPlatform {
  XFile? next;
  int opens = 0;

  @override
  Future<LostDataResponse> getLostData() async => LostDataResponse.empty();

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    expect(source, ImageSource.gallery);
    opens++;
    return next;
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Photo Tools share one dock and keep A and B independent', (
    tester,
  ) async {
    final frameTimings = <ui.FrameTiming>[];
    void collectFrameTimings(List<ui.FrameTiming> timings) {
      frameTimings.addAll(timings);
    }

    binding.addTimingsCallback(collectFrameTimings);
    addTearDown(() => binding.removeTimingsCallback(collectFrameTimings));

    void mark(String step) {
      var worstBuildMs = 0;
      var worstRasterMs = 0;
      for (final timing in frameTimings) {
        if (timing.buildDuration.inMilliseconds > worstBuildMs) {
          worstBuildMs = timing.buildDuration.inMilliseconds;
        }
        if (timing.rasterDuration.inMilliseconds > worstRasterMs) {
          worstRasterMs = timing.rasterDuration.inMilliseconds;
        }
      }
      debugPrint(
        'PHOTO_TOOLS_STEP: $step | frames=${frameTimings.length} '
        'maxBuild=${worstBuildMs}ms maxRaster=${worstRasterMs}ms',
      );
    }

    mark('test-start');
    final directory = await getTemporaryDirectory();
    Future<File> fixture(String side, bool transparent) async {
      final photo = img.Image(width: 160, height: 200, numChannels: 4);
      for (final pixel in photo) {
        pixel
          ..r = side == 'A' ? 218 : 44
          ..g = 125
          ..b = side == 'A' ? 46 : 220
          ..a = transparent && pixel.x < 55 ? 0 : 255;
      }
      return File('${directory.path}/photo-tools-$side.png')
          .writeAsBytes(img.encodePng(photo));
    }

    final a = await fixture('A', true);
    final b = await fixture('B', false);
    mark('fixtures-ready');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'voting_pro_project_v1',
      jsonEncode({
        'imageA': a.path,
        'imageB': b.path,
        'showVs': true,
      }),
    );
    await voting_pro.runVotingPro(automaticGuide: false);
    mark('app-main-returned');
    await tester.pumpAndSettle();
    mark('initial-layout-settled');
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();

    final normal = find.byKey(const PageStorageKey('main-toolbar'));
    final toolbar = find.byKey(const ValueKey('photo-toolbar'));
    final scroll = find.byKey(const ValueKey('photo-tool-scroll'));
    final back = find.descendant(of: toolbar, matching: find.text('Back'));
    final remover = find.byType(BackgroundRemoverPage);
    final bounds = tester.getRect(normal);

    Finder action(String title) =>
        find.descendant(of: toolbar, matching: find.text(title));

    // Image transparency is decoded asynchronously in a worker isolate.
    // Wait for the real result, rather than assuming the first settled frame
    // means the photo analysis has finished.
    Future<void> waitForBackgroundAnalysis() async {
      final panel = find.byType(PhotoBackgroundSettings);
      expect(panel, findsOneWidget);
      for (var attempt = 0; attempt < 100; attempt++) {
        if (find.descendant(
          of: panel,
          matching: find.byType(LinearProgressIndicator),
        ).evaluate().isEmpty) {
          await tester.pumpAndSettle();
          return;
        }
        await tester.pump(const Duration(milliseconds: 100));
      }
      fail('Photo background analysis did not finish');
    }

    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> capture(String filename) async {
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      mark('screenshot-start:$filename');
      await binding.takeScreenshot(filename);
      mark('screenshot-complete:$filename');
    }

    Finder viewportFor(String side) =>
        find.byKey(ValueKey('editor-photo-viewport-$side'));
    Finder imageFor(String side) => find.descendant(
          of: viewportFor(side),
          matching: find.byType(Image),
        );
    String pathOf(String side) =>
        tester.widget<TemplatePhotoViewport>(viewportFor(side)).file!.path;

    await capture('photo-01-default');
    mark('default-screen-captured');
    final mainRemoverButton = find.descendant(of: normal, matching: find.text('BG Remover'));
    await tester.scrollUntilVisible(mainRemoverButton, 180, scrollable: find.descendant(of: normal, matching: find.byType(Scrollable)));
    mark('main-remover-open-start');
    await tap(mainRemoverButton);
    mark('main-remover-open-complete');
    final mainDock = find.byKey(const ValueKey('main-remover-dock'));
    expect(mainDock, findsOneWidget);
    expect(normal, findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.text('Auto Remove Background'), findsOneWidget);
    expect(find.text('Custom Remove'), findsOneWidget);
    await tap(find.text('Photo B'));
    mark('remover-target-b-selected');
    await tap(find.text('Custom Remove'));
    mark('custom-remover-opened');
    expect(find.byKey(const ValueKey('inline-cutout-brush')), findsOneWidget);
    await tap(find.byKey(const ValueKey('main-remover-back')));
    mark('main-remover-closed');
    expect(mainDock, findsNothing);
    expect(normal, findsOneWidget);
    expect(pathOf('A'), a.path);
    expect(pathOf('B'), b.path);
    await tap(imageFor('A'));
    mark('photo-a-selected');
    expect(normal, findsNothing);
    expect(tester.getRect(toolbar), bounds);
    expect(find.byKey(const ValueKey('photo-selection-A')), findsOneWidget);
    expect(find.byKey(const ValueKey('photo-selection-B')), findsNothing);
    final backBounds = tester.getRect(back);
    expect(backBounds.right, lessThan(tester.getRect(scroll).left));
    await capture('photo-02-side-a');
    mark('photo-a-captured');

    final bSize = tester.getSize(imageFor('B'));
    final aSize = tester.getRect(imageFor('A')).width;
    await tap(action('Zoom In'));
    expect(tester.getRect(imageFor('A')).width, greaterThan(aSize));
    expect(tester.getSize(imageFor('B')), bSize);
    await tap(action('Zoom Out'));
    await tap(action('Backgrounds'));
    await waitForBackgroundAnalysis();
    expect(find.text('Premium photo backgrounds'), findsOneWidget);
    mark('photo-a-backgrounds-opened');
    await tap(find.text('Ocean'));
    mark('photo-a-ocean-selected');
    expect(tester.getRect(toolbar), bounds);
    expect(tester.getRect(back), backBounds);
    await capture('photo-03-side-a-backgrounds');
    await tap(action('Remove Background'));
    mark('photo-a-inline-remover-opened');
    expect(find.text('Remove Background — A Side'), findsOneWidget);
    await capture('photo-08-side-a-inline-remover');
    final close = find.byKey(const ValueKey('inline-remover-close'));
    expect(tester.getCenter(close).dx, greaterThan(tester.getCenter(remover).dx));
    await tap(close);
    mark('photo-a-inline-remover-closed');
    expect(remover, findsNothing);
    expect(toolbar, findsOneWidget);
    expect(tester.getRect(toolbar), bounds);
    expect(pathOf('A'), a.path);
    expect(pathOf('B'), b.path);

    await tap(imageFor('B'));
    mark('photo-b-selected');
    expect(find.text('Backgrounds — A Side'), findsNothing);
    expect(find.byKey(const ValueKey('photo-selection-B')), findsOneWidget);
    expect(find.byKey(const ValueKey('photo-selection-A')), findsNothing);
    await capture('photo-04-side-b');
    await tap(action('Backgrounds'));
    await waitForBackgroundAnalysis();
    mark('photo-b-backgrounds-opened');
    expect(
      find.text('Use Remove Background first to reveal a photo background.'),
      findsOneWidget,
    );
    expect(find.byType(PhotoSceneCard), findsNothing);
    await tap(action('Remove Background'));
    mark('photo-b-inline-remover-opened');
    expect(find.text('Remove Background — B Side'), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.getRect(toolbar), bounds);
    expect(tester.getRect(back), backBounds);
    await capture('photo-05-side-b-inline-remover');

    await tap(find.descendant(of: remover, matching: find.text('Erase')));
    mark('photo-b-erase-mode-selected');
    final preview = find.byKey(const ValueKey('inline-cutout-brush'));
    await tester.ensureVisible(preview);
    await tester.pumpAndSettle();
    final touch = tester.getCenter(preview);
    final stroke = await tester.startGesture(touch - const Offset(16, 0));
    await stroke.moveTo(touch + const Offset(16, 0));
    await tester.pump();
    await stroke.moveTo(touch + const Offset(32, 0));
    await stroke.up();
    await tester.pumpAndSettle();
    mark('photo-b-erase-stroke-complete');

    expect(find.descendant(of: remover, matching: find.text('Apply')), findsNothing);
    expect(remover, findsOneWidget);
    expect(pathOf('A'), a.path);
    expect(pathOf('B'), isNot(b.path));
    mark('photo-b-cutout-written');
    final cutout = img.decodePng(await File(pathOf('B')).readAsBytes())!;
    mark('photo-b-cutout-decoded');
    expect(cutout.any((pixel) => pixel.a == 0), isTrue);
    await capture('photo-06-side-b-cutout-applied');
    final appliedPath = pathOf('B');
    await tap(close);
    mark('photo-b-inline-remover-closed');
    expect(remover, findsNothing);
    expect(toolbar, findsOneWidget);
    expect(pathOf('B'), appliedPath);

    await tap(back);
    mark('photo-toolbar-closed');
    expect(toolbar, findsNothing);
    expect(tester.getRect(normal), bounds);
    expect(find.byKey(const ValueKey('photo-selection-B')), findsNothing);
    await capture('photo-07-back-restored');

    // Regression for the reported narrow portraits: return real fixture files
    // through the gallery platform interface and exercise the production
    // picker, storage, layout and Fit Photo action on the Android emulator.
    final gallery = _PhotoLayoutGallery();
    final previousPicker = ImagePickerPlatform.instance;
    ImagePickerPlatform.instance = gallery;
    try {
      final dynamic editor = tester.state(find.byType(voting_pro.Editor));
      for (final (side, width, height) in [
        ('A', 180, 280),
        ('B', 240, 300),
      ]) {
        final photo = img.Image(width: width, height: height);
        for (final pixel in photo) {
          pixel
            ..r = pixel.x < 8 ? 255 : 48
            ..g = pixel.y < 8 ? 255 : 180
            ..b = pixel.y >= height - 8 ? 255 : 90;
        }
        final file = await File('${directory.path}/layout-$side.png')
            .writeAsBytes(img.encodePng(photo));
        gallery.next = XFile(file.path);
        final other = side == 'A' ? 'B' : 'A';
        final previousPath = pathOf(side);
        final otherPath = pathOf(other);
        await (editor.pick(side == 'A') as Future<void>);
        await tester.pumpAndSettle();
        expect(pathOf(side), isNot(previousPath));
        expect(pathOf(other), otherPath);
        expect(
          await File(pathOf(side)).readAsBytes(),
          orderedEquals(await file.readAsBytes()),
          reason: 'Gallery import must retain every original pixel',
        );
        final viewport =
            tester.widget<TemplatePhotoViewport>(viewportFor(side));
        expect(viewport.photoInsets.left, 4);
        expect(viewport.photoInsets.right, 4);
        expect(viewport.scale, 1);
        expect(viewport.offset, Offset.zero);
        final image = imageFor(side);
        expect(tester.widget<Image>(image).fit, BoxFit.contain);
        final aperture = tester.getRect(viewportFor(side));
        final photoRect = tester.getRect(image);
        expect(photoRect.width, closeTo(aperture.width - 8, .01));
        final name = find.byKey(ValueKey('photo-name-strip-$side'));
        expect(
          photoRect.bottom,
          lessThanOrEqualTo(tester.getRect(name).top - 3.9),
        );
        final fitted = applyBoxFit(
          BoxFit.contain,
          Size(width.toDouble(), height.toDouble()),
          photoRect.size,
        );
        expect(fitted.source, Size(width.toDouble(), height.toDouble()));
        await tap(action('Zoom In'));
        await tap(action('Fit Photo'));
        await tap(action('Zoom Out'));
        final smaller =
            tester.widget<TemplatePhotoViewport>(viewportFor(side));
        expect(smaller.scale, lessThan(1));
        final beforePan = tester.getRect(image);
        final gesture = await tester.startGesture(beforePan.center);
        await gesture.moveBy(const Offset(20, 18));
        await tester.pump();
        await gesture.moveBy(const Offset(20, 18));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(tester.getRect(image).center, isNot(beforePan.center));
        await tap(action('Fit Photo'));
        expect(
          tester.widget<TemplatePhotoViewport>(viewportFor(side)).scale,
          1,
        );
        expect(tester.getRect(image), photoRect);
      }
      expect(gallery.opens, 2);
      await tap(back);
      await capture('photo-11-gallery-full-width-fit');
      mark('gallery-full-width-fit-verified');
    } finally {
      ImagePickerPlatform.instance = previousPicker;
    }

    // Capture the real procedural painter on Android, not a generated
    // reference image. The two sheets expose every A/B scene for review.
    mark('scene-contact-sheets-start');
    for (final side in [true, false]) {
      mark(side ? 'scene-contact-sheet-a-start' : 'scene-contact-sheet-b-start');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: const Color(0xff101827),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  children: [
                    for (var row = 0; row < 5; row++)
                      Expanded(
                        child: Row(
                          children: [
                            for (var column = 0; column < 4; column++)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(3),
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(5),
                                          child: SizedBox.expand(
                                            child: PhotoSceneArt(
                                              PhotoScene.values[row * 4 + column],
                                              sideA: side,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        height: 24,
                                        child: Center(
                                          child: Text(
                                            PhotoScene.values[row * 4 + column].en,
                                            maxLines: 2,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PhotoSceneArt), findsNWidgets(20));
      expect(tester.takeException(), isNull);
      await capture(side ? 'photo-09-all-scenes-a' : 'photo-10-all-scenes-b');
      mark(side ? 'scene-contact-sheet-a-complete' : 'scene-contact-sheet-b-complete');
    }
  });
  testWidgets('Ready-made template photo backgrounds stay independent on Android', (
    tester,
  ) async {
    final directory = await getTemporaryDirectory();
    Future<File> fixture(String side, int red) async {
      final photo = img.Image(width: 160, height: 200, numChannels: 4);
      for (final pixel in photo) {
        pixel
          ..r = red
          ..g = 125
          ..b = 190
          ..a = pixel.x < 55 ? 0 : 255;
      }
      return File('${directory.path}/template-background-$side.png')
          .writeAsBytes(img.encodePng(photo));
    }

    final a = await fixture('A', 218);
    final b = await fixture('B', 44);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'voting_pro_project_v1',
      jsonEncode({
        'imageA': a.path,
        'imageB': b.path,
        'selectedReadyMadeTemplate': 'royal_a_vs_b_battle',
      }),
    );
    await voting_pro.runVotingPro(automaticGuide: false);
    await tester.pumpAndSettle();

    // Image transparency is decoded asynchronously in a worker isolate.
    // Wait for the real result, rather than assuming the first settled frame
    // means the photo analysis has finished.
    Future<void> waitForBackgroundAnalysis() async {
      final panel = find.byType(PhotoBackgroundSettings);
      expect(panel, findsOneWidget);
      for (var attempt = 0; attempt < 100; attempt++) {
        if (find.descendant(
          of: panel,
          matching: find.byType(LinearProgressIndicator),
        ).evaluate().isEmpty) {
          await tester.pumpAndSettle();
          return;
        }
        await tester.pump(const Duration(milliseconds: 100));
      }
      fail('Photo background analysis did not finish');
    }

    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<Finder> revealScene(String id) async {
      final card = find.byKey(ValueKey(id));
      final gallery = find.descendant(
        of: find.byType(PhotoBackgroundSettings),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(card, 72, scrollable: gallery);
      await tester.pumpAndSettle();
      return card;
    }

    await tap(find.text('A BG'));
    await waitForBackgroundAnalysis();
    expect(find.text('Backgrounds — A Side'), findsOneWidget);
    await tap(await revealScene('scene-arena'));
    final aBackground = find.byKey(
      const ValueKey('template-photo-background-A'),
    );
    expect(aBackground, findsOneWidget);
    expect(
      find.descendant(of: aBackground, matching: find.byType(PhotoSceneArt)),
      findsOneWidget,
    );

    await tap(find.text('B BG'));
    await waitForBackgroundAnalysis();
    expect(find.text('Backgrounds — B Side'), findsOneWidget);
    await tap(await revealScene('scene-cage'));
    final bBackground = find.byKey(
      const ValueKey('template-photo-background-B'),
    );
    expect(bBackground, findsOneWidget);
    expect(
      find.descendant(of: bBackground, matching: find.byType(PhotoSceneArt)),
      findsOneWidget,
    );

    await tap(find.text('A BG'));
    await waitForBackgroundAnalysis();
    expect(
      tester.widget<PhotoSceneCard>(await revealScene('scene-arena')).selected,
      isTrue,
    );
    await tap(find.text('B BG'));
    await waitForBackgroundAnalysis();
    expect(
      tester.widget<PhotoSceneCard>(await revealScene('scene-cage')).selected,
      isTrue,
    );
    expect(tester.takeException(), isNull);

    // Select the new template through the actual editor gallery, preserving
    // both existing photos and backgrounds. Exercise the shared Fit action.
    await tap(find.text('Templates'));
    final grid = find.byType(GridView);
    final king = find.descendant(of: grid, matching: find.text('King Number One'));
    await tester.scrollUntilVisible(king, 100,
      scrollable: find.descendant(of: grid, matching: find.byType(Scrollable)));
    await tap(king);
    expect(find.byType(KingNumberOneTemplate), findsOneWidget);
    for (final (side, source) in [('A', a), ('B', b)]) {
      final slot = find.byKey(ValueKey('king-photo-$side'));
      expect(tester.widget<TemplatePhotoViewport>(slot).file?.path, source.path);
      await tap(find.text('Fit Photo $side'));
      expect(tester.widget<TemplatePhotoViewport>(slot).scale, 1);
      expect(tester.widget<TemplatePhotoViewport>(slot).offset, Offset.zero);
      expect(find.byKey(ValueKey('king-name-$side')), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
