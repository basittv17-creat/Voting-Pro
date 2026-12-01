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
  _ProjectDirectoryProvider(this.directory);
  final Directory directory;

  @override
  Future<String?> getApplicationSupportPath() async => directory.path;
}

void main() {
  testWidgets(
    'rapid photo replacements clean staged files and retain one durable backup',
    (tester) async {
      final root =
          Directory.systemTemp.createTempSync('voting-file-lifecycle-');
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
          ..writeAsBytesSync(img.encodePng(
            img.Image(width: 32 + index, height: 48 + index, numChannels: 4),
          ));
        return XFile(source.path);
      }

      await tester.pumpWidget(const MaterialApp(home: Editor()));
      await tester.pumpAndSettle();
      final editor = tester.state(find.byType(Editor)) as dynamic;
      final prefs = await SharedPreferences.getInstance();

      Future<void> choose(int index) async {
        gallery.nextImage = makePhoto(index);
        await tester.runAsync(() => editor.pick(true) as Future<void>);
        await tester.pump();
      }

      Future<void> flushSave() async {
        await tester.pump(const Duration(milliseconds: 700));
        await tester.runAsync(() => Future<void>.delayed(
              const Duration(milliseconds: 200),
            ));
        await tester.pumpAndSettle();
      }

      for (var index = 0; index < 20; index++) {
        await choose(index);
      }
      await tester.runAsync(() async {
        await (editor.projectRestoreFuture as Future<void>);
      });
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
}
