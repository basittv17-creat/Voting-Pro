import 'dart:convert';
import 'dart:io';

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
import 'package:voting_pro/widgets/template_photo_viewport.dart';

class _GallerySpy extends ImagePickerPlatform {
  int opens = 0;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    expect(source, ImageSource.gallery);
    opens++;
    return null;
  }
}

class _Directories extends PathProviderPlatform {
  _Directories(this.root);

  final Directory root;

  @override
  Future<String?> getApplicationSupportPath() async => root.path;

  @override
  Future<String?> getApplicationDocumentsPath() async => root.path;
}

void main() {
  testWidgets(
      'Tap and pinch both photos without opening the picker in all templates', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('voting-photo-gestures-');
    addTearDown(() => root.deleteSync(recursive: true));
    final project = Directory('${root.path}/voting_pro_project')..createSync();
    final bitmap = img.encodePng(img.Image(width: 240, height: 180));
    final a = File('${project.path}/side_a_1.png')..writeAsBytesSync(bitmap);
    final b = File('${project.path}/side_b_1.png')..writeAsBytesSync(bitmap);
    final gallery = _GallerySpy();
    final oldPicker = ImagePickerPlatform.instance;
    final oldDirectories = PathProviderPlatform.instance;
    final oldLanguage = AppLanguage.current;
    ImagePickerPlatform.instance = gallery;
    PathProviderPlatform.instance = _Directories(root);
    AppLanguage.current = 'en';
    addTearDown(() {
      ImagePickerPlatform.instance = oldPicker;
      PathProviderPlatform.instance = oldDirectories;
      AppLanguage.current = oldLanguage;
    });
    tester.view.physicalSize = const Size(840, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const projectKey = 'voting_pro_project_v1';
    SharedPreferences.setMockInitialValues({
      projectKey: jsonEncode({
        'version': 1,
        'imageA': a.path,
        'imageB': b.path,
        'showVs': false,
      }),
    });

    Future<void> openEditor() async {
      await tester.runAsync(() async {
        await tester.pumpWidget(const MaterialApp(home: Editor()));
        final dynamic editor = tester.state(find.byType(Editor));
        await (editor.projectRestoreFuture as Future<void>).timeout(
          const Duration(seconds: 8),
        );
      });
      await tester.pumpAndSettle();
    }

    Finder viewport(File photo) => find.byWidgetPredicate(
          (widget) =>
              widget is TemplatePhotoViewport &&
              widget.file?.path == photo.path,
        );

    double scaleOf(Finder photo) {
      final transforms = tester.widgetList<Transform>(
        find.descendant(of: photo, matching: find.byType(Transform)),
      );
      return transforms.fold<double>(
        1,
        (largest, widget) => widget.transform.storage[0] > largest
            ? widget.transform.storage[0]
            : largest,
      );
    }

    Future<void> checkBoth(String name, {bool dedicated = false}) async {
      for (final (side, photo) in [('A', a), ('B', b)]) {
        final target = viewport(photo);
        expect(target, findsOneWidget, reason: '$name photo $side');
        expect(tester.widget<TemplatePhotoViewport>(target).faceCenteringSide,
            side == 'A',
            reason: '$name face-centering side');
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        final rect = tester.getRect(target);
        final focus = Offset(rect.center.dx, rect.top + rect.height * .46);
        await tester.tapAt(focus);
        await tester.pumpAndSettle();
        expect(gallery.opens, 0, reason: '$name tap $side');
        if (dedicated) {
          expect(tester.widget<TemplatePhotoViewport>(target).selected, isTrue,
              reason: '$name selected $side');
        } else {
          expect(find.byKey(ValueKey('photo-selection-$side')), findsOneWidget,
              reason: '$name selected $side');
        }

        final before = scaleOf(target);
        final other = viewport(side == 'A' ? b : a);
        final otherBefore = scaleOf(other);
        final zoomFocus = tester.getRect(target).center;
        final one = await tester.startGesture(zoomFocus - const Offset(22, 0));
        final two = await tester.startGesture(zoomFocus + const Offset(22, 0));
        for (var step = 0; step < 3; step++) {
          await one.moveBy(const Offset(-14, 0));
          await two.moveBy(const Offset(14, 0));
          await tester.pump();
        }
        await one.up();
        await two.up();
        await tester.pumpAndSettle();
        expect(gallery.opens, 0, reason: '$name pinch $side');
        expect(scaleOf(target), greaterThan(before),
            reason: '$name zoom $side');
        expect(scaleOf(other), closeTo(otherBefore, .001),
            reason: '$name unchanged other side');
      }
    }

    await openEditor();
    await checkBoth('Classic editor');
    Future<void> closeClassicPhotoTools() async {
      final back = find.descendant(
        of: find.byKey(const ValueKey('photo-toolbar')),
        matching: find.text('Back'),
      );
      await tester.tap(back);
      await tester.pumpAndSettle();
    }

    await closeClassicPhotoTools();
    const templates = {
      'Royal Battle': true,
      'Tagra Muqabla': true,
      'Neon Purple VS': true,
      'Metallic VS Battle': true,
      'Royal Emerald — Dart Drawn': true,
      'Royal Blue': false,
      'Gold Crown': false,
      'Neon Battle': false,
      'Red & Gold': false,
      'Blue & Gold': false,
      'Tagra Muqabala — Blue vs Fire': true,
      'Tagra Muqabala — Amethyst Inferno': true,
      'Tagra Muqabla — Royal Thunder': true,
      'Tagra Muqabla — Emerald Fire': true,
      'Sapphire vs Crimson': true,
      'Emerald vs Amber': true,
      'King Number One': true,
    };
    var dedicated = false;
    for (final entry in templates.entries) {
      final templatesButton = find.text(
        dedicated ? 'Templates' : 'Ready-made Templates',
      );
      await tester.ensureVisible(templatesButton);
      await tester.tap(templatesButton);
      await tester.pumpAndSettle();
      final grid = find.byType(GridView);
      final tile = find.descendant(of: grid, matching: find.text(entry.key));
      await tester.scrollUntilVisible(
        tile,
        100,
        scrollable:
            find.descendant(of: grid, matching: find.byType(Scrollable)),
      );
      await Scrollable.ensureVisible(tester.element(tile), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      dedicated = entry.value;

      if (dedicated) {
        for (final side in ['A', 'B']) {
          final fit = find.text('Fit Photo $side');
          await tester.ensureVisible(fit);
          await tester.tap(fit);
          await tester.pumpAndSettle();
        }
      } else {
        // The classic presets preserve each independent crop. Reset before
        // checking again so every test starts below the maximum zoom.
        for (final side in ['A', 'B']) {
          await tester.tap(viewport(side == 'A' ? a : b));
          await tester.pumpAndSettle();
          final fit = find.text('Fit Photo');
          await tester.ensureVisible(fit);
          await tester.tap(fit);
          await tester.pumpAndSettle();
        }
        await closeClassicPhotoTools();
      }

      await checkBoth(entry.key, dedicated: dedicated);
      if (!dedicated) {
        await closeClassicPhotoTools();
      }
    }

    for (final side in ['A', 'B']) {
      final replace = find.text('Change Photo $side');
      await tester.ensureVisible(replace);
      await tester.tap(replace);
      await tester.pumpAndSettle();
    }
    expect(gallery.opens, 2,
        reason: 'Explicit replacement works on both sides');
    await tester.pumpWidget(const SizedBox.shrink());

    SharedPreferences.setMockInitialValues({
      projectKey: jsonEncode({'version': 1, 'showVs': false}),
    });
    await openEditor();
    await tester.tap(find.byKey(const ValueKey('photo-frame-A')));
    await tester.pumpAndSettle();
    expect(gallery.opens, 3, reason: 'Empty classic photo still opens gallery');
    await tester.pumpWidget(const SizedBox.shrink());

    SharedPreferences.setMockInitialValues({
      projectKey: jsonEncode({
        'version': 1,
        'selectedReadyMadeTemplate': 'royal_a_vs_b_battle',
        'showVs': false,
      }),
    });
    await openEditor();
    for (final side in ['A', 'B']) {
      await tester.tap(find.byKey(ValueKey('editor-photo-viewport-$side')));
      await tester.pumpAndSettle();
    }
    expect(gallery.opens, 5, reason: 'Both empty template slots open gallery');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
