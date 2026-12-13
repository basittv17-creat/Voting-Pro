import 'dart:async';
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
import 'package:voting_pro/main.dart';

const _projectKey = 'voting_pro_project_v1';
const _backupKey = 'voting_pro_project_backup_v1';

class _Gallery extends ImagePickerPlatform {
  XFile? nextImage;
  List<XFile>? lostImages;

  @override
  Future<LostDataResponse> getLostData() async =>
      LostDataResponse(files: lostImages);

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    expect(source, ImageSource.gallery);
    return nextImage;
  }
}

class _ProjectDirectoryProvider extends PathProviderPlatform {
  _ProjectDirectoryProvider(
    this.directory, {
    this.firstSupportPathGate,
    this.firstSupportPathEntered,
  });
  final Directory directory;
  final Completer<void>? firstSupportPathGate;
  final Completer<void>? firstSupportPathEntered;
  int _supportPathRequests = 0;

  @override
  Future<String?> getApplicationSupportPath() async {
    if (_supportPathRequests++ == 0 && firstSupportPathGate != null) {
      if (firstSupportPathEntered != null &&
          !firstSupportPathEntered!.isCompleted) {
        firstSupportPathEntered!.complete();
      }
      await firstSupportPathGate!.future;
    }
    return directory.path;
  }

  @override
  Future<String?> getApplicationDocumentsPath() async => directory.path;
}

void main() {
  testWidgets('Recovered gallery result is saved to the recorded side', (
    tester,
  ) async {
    final root =
        Directory.systemTemp.createTempSync('voting-gallery-recovery-');
    final oldPicker = ImagePickerPlatform.instance;
    final oldProvider = PathProviderPlatform.instance;
    final first = File('${root.path}/a.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 20, height: 20)));
    final lost = File('${root.path}/recovered.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 24, height: 30)));
    ImagePickerPlatform.instance = _Gallery()..lostImages = [XFile(lost.path)];
    PathProviderPlatform.instance = _ProjectDirectoryProvider(root);
    addTearDown(() {
      ImagePickerPlatform.instance = oldPicker;
      PathProviderPlatform.instance = oldProvider;
      root.deleteSync(recursive: true);
    });
    const marker = 'voting_pro_pending_gallery_side';
    SharedPreferences.setMockInitialValues({
      marker: 'b',
      _projectKey: jsonEncode({'imageA': first.path}),
    });

    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      final editor = tester.state(find.byType(Editor)) as dynamic;
      await (editor.projectRestoreFuture as Future<void>);
      await (editor.recoverGalleryPhoto() as Future<void>);
    });
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    final data =
        jsonDecode(prefs.getString(_projectKey)!) as Map<String, dynamic>;
    expect(prefs.getString(marker), isNull);
    final left = File(data['imageA'] as String);
    final right = File(data['imageB'] as String);
    expect(left.readAsBytesSync(), first.readAsBytesSync());
    expect(right.readAsBytesSync(), lost.readAsBytesSync());
    expect(right.path, contains('/side_b_'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Startup removes orphan sidecars and fonts outside the backup', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('voting-orphan-assets-');
    final provider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _ProjectDirectoryProvider(root);
    addTearDown(() {
      PathProviderPlatform.instance = provider;
      root.deleteSync(recursive: true);
    });
    final project = Directory('${root.path}/voting_pro_project')..createSync();
    final orphanHistory = File('${root.path}/voting_pro_cutout_1.png.history')
      ..writeAsBytesSync([1]);
    final kept = File('${root.path}/voting_pro_cutout_2.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 12, height: 12)));
    final keptHistory = File('${kept.path}.history')..writeAsBytesSync([1]);
    final keptFont = File('${project.path}/custom_font_1.ttf')
      ..writeAsBytesSync([1]);
    final orphanFont = File('${project.path}/custom_font_2.ttf')
      ..writeAsBytesSync([1]);
    final external = File('${root.path}/custom_font_3.ttf')
      ..writeAsBytesSync([1]);
    SharedPreferences.setMockInitialValues({
      _projectKey: jsonEncode({'imageA': kept.path}),
      _backupKey: jsonEncode({
        'customFontPaths': {'0': keptFont.path},
      }),
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      final editor = tester.state(find.byType(Editor)) as dynamic;
      await (editor.projectRestoreFuture as Future<void>);
    });
    await tester.pumpAndSettle();
    expect(orphanHistory.existsSync(), isFalse);
    expect(orphanFont.existsSync(), isFalse);
    expect(kept.existsSync() && keptHistory.existsSync(), isTrue);
    expect(keptFont.existsSync() && external.existsSync(), isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('A missing photo recovers from backup without replacing text', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('voting-recovery-');
    addTearDown(() => root.deleteSync(recursive: true));
    final oldPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _ProjectDirectoryProvider(root);
    addTearDown(() => PathProviderPlatform.instance = oldPathProvider);
    final previous = File('${root.path}/previous.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 32, height: 48)));
    final currentB = File('${root.path}/current-b.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 48, height: 32)));
    SharedPreferences.setMockInitialValues({
      _projectKey: jsonEncode({
        'imageA': '${root.path}/missing.png',
        'imageB': currentB.path,
        'overlays': ['Latest text'],
        'textOverlayIds': [0],
      }),
      _backupKey: jsonEncode({
        'imageA': previous.path,
        'overlays': ['Previous text'],
        'textOverlayIds': [0],
      }),
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: Editor()));
      final editor = tester.state(find.byType(Editor)) as dynamic;
      await (editor.projectRestoreFuture as Future<void>).timeout(
        const Duration(seconds: 5),
      );
    });
    await tester.pumpAndSettle();
    final editor = tester.state(find.byType(Editor)) as dynamic;
    expect(editor.a.path, previous.path);
    expect(editor.b.path, currentB.path);
    expect(find.text('Latest text'), findsOneWidget);
    expect(find.text('Previous text'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'rapid photo replacements clean staged files and retain one durable backup',
    (tester) async {
      final root = Directory.systemTemp.createTempSync(
        'voting-file-lifecycle-',
      );
      addTearDown(() => root.deleteSync(recursive: true));
      final support = Directory('${root.path}/support')..createSync();
      final gallery = _Gallery();
      final oldPicker = ImagePickerPlatform.instance;
      final oldPathProvider = PathProviderPlatform.instance;
      ImagePickerPlatform.instance = gallery;
      PathProviderPlatform.instance = _ProjectDirectoryProvider(support);
      SharedPreferences.setMockInitialValues({});
      addTearDown(() {
        ImagePickerPlatform.instance = oldPicker;
        PathProviderPlatform.instance = oldPathProvider;
      });

      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      XFile makePhoto(int index) {
        final source = File('${root.path}/source-$index.png')
          ..writeAsBytesSync(
            img.encodePng(
              img.Image(width: 32 + index, height: 48 + index, numChannels: 4),
            ),
          );
        return XFile(source.path);
      }

      await tester.runAsync(() async {
        await tester.pumpWidget(const MaterialApp(home: Editor()));
        final editor = tester.state(find.byType(Editor)) as dynamic;
        await (editor.projectRestoreFuture as Future<void>).timeout(
          const Duration(seconds: 5),
        );
      });
      await tester.pumpAndSettle();
      final editor = tester.state(find.byType(Editor)) as dynamic;
      final prefs = await SharedPreferences.getInstance();

      Future<void> choose(int index) async {
        gallery.nextImage = makePhoto(index);
        await tester.runAsync(() => editor.pick(true) as Future<void>);
        await tester.pump();
      }

      Future<void> flushSave() async {
        await tester.runAsync(() async {
          editor.didChangeAppLifecycleState(AppLifecycleState.inactive);
          await (editor.projectSaveFuture as Future<void>).timeout(
            const Duration(seconds: 5),
          );
        });
        await tester.pumpAndSettle();
      }

      for (var index = 0; index < 20; index++) {
        await choose(index);
      }
      await flushSave();

      final firstSnapshot =
          jsonDecode(prefs.getString(_projectKey)!) as Map<String, dynamic>;
      final firstPath = firstSnapshot['imageA'] as String;
      final projectDir = Directory('${support.path}/voting_pro_project');
      expect(projectDir.listSync().whereType<File>(), hasLength(1));
      expect(File(firstPath).existsSync(), isTrue);

      await choose(20);
      await flushSave();
      final secondSnapshot =
          jsonDecode(prefs.getString(_projectKey)!) as Map<String, dynamic>;
      final secondPath = secondSnapshot['imageA'] as String;
      final firstBackup =
          jsonDecode(prefs.getString(_backupKey)!) as Map<String, dynamic>;
      expect(firstBackup['imageA'], firstPath);
      expect(File(firstPath).existsSync(), isTrue);
      expect(File(secondPath).existsSync(), isTrue);

      await choose(21);
      await flushSave();
      final thirdSnapshot =
          jsonDecode(prefs.getString(_projectKey)!) as Map<String, dynamic>;
      final thirdPath = thirdSnapshot['imageA'] as String;
      final secondBackup =
          jsonDecode(prefs.getString(_backupKey)!) as Map<String, dynamic>;
      expect(secondBackup['imageA'], secondPath);
      expect(File(firstPath).existsSync(), isFalse);
      expect(File(secondPath).existsSync(), isTrue);
      expect(File(thirdPath).existsSync(), isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'photo selected during restore survives the older saved snapshot',
    (tester) async {
      final root = Directory.systemTemp.createTempSync('voting-restore-race-');
      addTearDown(() => root.deleteSync(recursive: true));
      final support = Directory('${root.path}/support')..createSync();
      final project = Directory('${support.path}/voting_pro_project')
        ..createSync();
      final oldA = File('${project.path}/side_a_1.png')
        ..writeAsBytesSync(
          img.encodePng(img.Image(width: 40, height: 60, numChannels: 4)),
        );
      final oldB = File('${project.path}/side_b_1.png')
        ..writeAsBytesSync(
          img.encodePng(img.Image(width: 40, height: 60, numChannels: 4)),
        );
      final newSource = File('${root.path}/new-photo.png')
        ..writeAsBytesSync(
          img.encodePng(img.Image(width: 48, height: 64, numChannels: 4)),
        );

      final gallery = _Gallery()..nextImage = XFile(newSource.path);
      final oldPicker = ImagePickerPlatform.instance;
      final oldPathProvider = PathProviderPlatform.instance;
      ImagePickerPlatform.instance = gallery;
      SharedPreferences.setMockInitialValues({
        _projectKey: jsonEncode({
          'version': 1,
          'imageA': oldA.path,
          'imageB': oldB.path,
        }),
      });
      addTearDown(() {
        ImagePickerPlatform.instance = oldPicker;
        PathProviderPlatform.instance = oldPathProvider;
      });

      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(() async {
        final restoreGate = Completer<void>();
        final restoreEntered = Completer<void>();
        PathProviderPlatform.instance = _ProjectDirectoryProvider(
          support,
          firstSupportPathGate: restoreGate,
          firstSupportPathEntered: restoreEntered,
        );
        await tester.pumpWidget(const MaterialApp(home: Editor()));
        final editor = tester.state(find.byType(Editor)) as dynamic;
        try {
          await restoreEntered.future.timeout(const Duration(seconds: 5));
          expect(find.text('Restoring project…'), findsOneWidget);
          expect(
            tester
                .widget<AbsorbPointer>(
                  find.ancestor(
                    of: find.text('Restoring project…'),
                    matching: find.byWidgetPredicate(
                      (widget) => widget is AbsorbPointer && widget.absorbing,
                    ),
                  ),
                )
                .absorbing,
            isTrue,
          );
          await (editor.pick(true) as Future<void>).timeout(
            const Duration(seconds: 5),
          );
        } finally {
          restoreGate.complete();
        }
        await (editor.projectRestoreFuture as Future<void>).timeout(
          const Duration(seconds: 5),
        );
        await (editor.projectSaveFuture as Future<void>).timeout(
          const Duration(seconds: 5),
        );
      });
      await tester.pumpAndSettle();
      expect(find.text('Restoring project…'), findsNothing);

      final prefs = await SharedPreferences.getInstance();
      final saved =
          jsonDecode(prefs.getString(_projectKey)!) as Map<String, dynamic>;
      final backup =
          jsonDecode(prefs.getString(_backupKey)!) as Map<String, dynamic>;
      expect(saved['imageA'], isNot(oldA.path));
      expect(saved['imageB'], oldB.path);
      expect(File(saved['imageA'] as String).existsSync(), isTrue);
      expect(backup['imageA'], oldA.path);
      expect(File(oldA.path).existsSync(), isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
