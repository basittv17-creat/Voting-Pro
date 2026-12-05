import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:voting_pro/app_language.dart';
import 'package:voting_pro/main.dart';
import 'package:voting_pro/widgets/photo_background_settings.dart';
import 'package:voting_pro/widgets/photo_scene.dart';
import 'package:voting_pro/widgets/template_photo_viewport.dart';

const _projectKey = 'voting_pro_project_v1';

class _TestProjectDirectoryProvider extends PathProviderPlatform {
  _TestProjectDirectoryProvider(this.directory);
  final Directory directory;

  @override
  Future<String?> getApplicationSupportPath() async => directory.path;

  @override
  Future<String?> getApplicationDocumentsPath() async => directory.path;
}

Future<void> _openRestoredEditor(WidgetTester tester) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(const MaterialApp(home: Editor()));
    final editor = tester.state(find.byType(Editor)) as dynamic;
    await (editor.projectRestoreFuture as Future<void>).timeout(
      const Duration(seconds: 5),
    );
  });
  await tester.pumpAndSettle();
}

File _transparentPhoto(Directory directory, String name, int red) {
  final image = img.Image(width: 48, height: 64, numChannels: 4);
  for (final pixel in image) {
    pixel
      ..r = red
      ..g = 120
      ..b = 210
      ..a = pixel.x < 24 ? 0 : 255;
  }
  final file = File('${directory.path}/$name.png');
  file.writeAsBytesSync(img.encodePng(image));
  return file;
}

void main() {
  setUp(() => AppLanguage.current = 'en');
  tearDown(() => AppLanguage.current = 'en');

  testWidgets(
    'Ready-made templates open independent A/B background panels after cutout',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync(
        'voting-template-bg-',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final photoA = _transparentPhoto(directory, 'photo-a', 220);
      final photoB = _transparentPhoto(directory, 'photo-b', 40);
      final oldPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _TestProjectDirectoryProvider(directory);
      addTearDown(() => PathProviderPlatform.instance = oldPathProvider);

      SharedPreferences.setMockInitialValues({
        _projectKey: jsonEncode({
          'imageA': photoA.path,
          'imageB': photoB.path,
          'selectedReadyMadeTemplate': 'royal_a_vs_b_battle',
        }),
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 820);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await _openRestoredEditor(tester);

      Future<void> tapTool(String title) async {
        final target = find.text(title);
        await tester.ensureVisible(target);
        await tester.pump();
        await tester.tap(target);
        await tester.pump();
      }

      await tapTool('A BG');
      expect(find.text('Backgrounds — A Side'), findsOneWidget);
      expect(find.byType(PhotoBackgroundSettings), findsOneWidget);

      await tapTool('B BG');
      expect(find.text('Backgrounds — B Side'), findsOneWidget);
      expect(find.byType(PhotoBackgroundSettings), findsOneWidget);

      final templates = find.text('Templates');
      await tester.ensureVisible(templates);
      await tester.pump();
      await tester.tap(templates);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Backgrounds — B Side'), findsNothing);
      expect(find.byType(PhotoBackgroundSettings), findsNothing);
      expect(find.byType(GridView), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Ready-made templates render photo backgrounds and select without a box',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync(
        'voting-template-art-',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final photoA = _transparentPhoto(directory, 'photo-a', 220);
      final photoB = _transparentPhoto(directory, 'photo-b', 40);
      final oldPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _TestProjectDirectoryProvider(directory);
      addTearDown(() => PathProviderPlatform.instance = oldPathProvider);
      const templates = [
        'royal_a_vs_b_battle',
        'tagra_muqabla',
        'tagra_muqabla_blue_fire',
        'tagra_amethyst_inferno',
        'neon_purple_showdown',
        'metallic_vs_battle',
        'dart_royal_emerald_battle',
        'royal_blue_pink',
        'classic_crown',
        'neon_battle',
        'red_gold_arena',
        'blue_gold_classic',
        'tagra_royal_thunder',
        'tagra_emerald_fire',
        'tagra_sapphire_crimson',
        'tagra_emerald_amber',
      ];
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 820);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      for (final template in templates) {
        SharedPreferences.setMockInitialValues({
          _projectKey: jsonEncode({
            'imageA': photoA.path,
            'imageB': photoB.path,
            'selectedReadyMadeTemplate': template,
            'photoBackgrounds': {'a': 'scene-arena', 'b': 'scene-cage'},
          }),
        });
        await tester.pumpWidget(const SizedBox.shrink());
        await _openRestoredEditor(tester);

        expect(
          find.byType(TemplatePhotoViewport),
          findsNWidgets(2),
          reason: '$template must use the shared full-image photo viewport',
        );
        for (final viewport in tester.widgetList<TemplatePhotoViewport>(
          find.byType(TemplatePhotoViewport),
        )) {
          expect(viewport.photoInsets.horizontal, greaterThan(0));
          expect(viewport.photoInsets.vertical, greaterThan(0));
          expect(viewport.scale, 1.0);
          expect(viewport.offset, Offset.zero);
        }
        for (final side in ['A', 'B']) {
          final background = find.byKey(
            ValueKey('template-photo-background-$side'),
          );
          expect(background, findsOneWidget, reason: template);
          expect(
            find.descendant(
              of: background,
              matching: find.byType(PhotoSceneArt),
            ),
            findsOneWidget,
            reason: '$template side $side',
          );
        }
        final goldBorder = Border.all(color: const Color(0xFFFFD36B), width: 3);
        final selectionBox = find.descendant(
          of: find.byType(TemplatePhotoViewport),
          matching: find.byWidgetPredicate((widget) {
            return widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).border == goldBorder;
          }),
        );
        for (final photo in [photoA, photoB]) {
          final viewport = find.byWidgetPredicate(
            (widget) =>
                widget is TemplatePhotoViewport &&
                widget.file?.path == photo.path,
          );
          await tester.tap(viewport);
          await tester.pump();
          expect(
            tester.widget<TemplatePhotoViewport>(viewport).selected,
            isTrue,
            reason:
                '$template must still select ${photo == photoA ? 'A' : 'B'}',
          );
          expect(selectionBox, findsNothing, reason: template);
        }
        expect(tester.takeException(), isNull, reason: template);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
