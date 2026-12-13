@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:voting_pro/services/project_files.dart';
import 'package:voting_pro/services/project_image.dart';

void main() {
  test('Browser cleanup preserves referenced cutouts and fonts', () async {
    final directory = await projectDirectory();
    final keep = '${directory.path}/voting_pro_cutout_21.png';
    final history = '$keep.history';
    final orphan = '${directory.path}/voting_pro_cutout_22.png.history';
    final font = '${directory.path}/custom_font_22.ttf';
    final paths = {keep, history, orphan, font};
    for (final path in paths) {
      await projectFile(path).writeAsBytes([1, 2, 3]);
    }
    addTearDown(() => removeBrowserFiles(paths));
    await persistBrowserFiles(paths);
    await pruneBrowserProjectFiles({keep, history});
    for (final path in paths) {
      await projectFile(path).delete();
    }
    await restoreBrowserFiles(paths);
    expect(await projectFile(keep).exists(), isTrue);
    expect(await projectFile(history).exists(), isTrue);
    expect(await projectFile(orphan).exists(), isFalse);
    expect(await projectFile(font).exists(), isFalse);
  });

  test('Browser photo bytes survive restoration and are removed on restart',
      () async {
    final directory = await projectDirectory();
    final path = '${directory.path}/side_a_1.png';
    final picked =
        XFile.fromData(Uint8List.fromList([1, 2, 3]), name: 'portrait.png');
    final file =
        await projectFile(path).writeAsBytes(await picked.readAsBytes());
    final photo = projectImage(file, fit: BoxFit.contain);
    expect((photo.image as MemoryImage).bytes, [1, 2, 3]);
    await persistBrowserFiles({path});
    await file.delete();
    await restoreBrowserFiles([path]);
    expect(await projectFile(path).readAsBytes(), [1, 2, 3]);
    await removeBrowserFiles({path});
    await projectFile(path).delete();
    await restoreBrowserFiles([path]);
    expect(await projectFile(path).exists(), isFalse);
  });
}
