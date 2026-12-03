@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:voting_pro/services/project_files.dart';
import 'package:voting_pro/services/project_image.dart';

void main() {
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

  test('Browser custom font pruning retains current and undo/redo references',
      () async {
    final directory = await projectDirectory();
    final current = '${directory.path}/custom_font_1001.ttf';
    final undo = '${directory.path}/custom_font_1002.otf';
    final obsolete = '${directory.path}/custom_font_1003.ttf';

    for (final path in [current, undo, obsolete]) {
      await projectFile(path).writeAsBytes([1, 2, 3, 4]);
    }
    await persistBrowserFiles({current, undo, obsolete});

    await pruneBrowserCustomFonts({current, undo});

    expect(await projectFile(current).exists(), isTrue);
    expect(await projectFile(undo).exists(), isTrue);
    expect(await projectFile(obsolete).exists(), isFalse);
    await restoreBrowserFiles([obsolete]);
    expect(await projectFile(obsolete).exists(), isFalse);
  });
}
