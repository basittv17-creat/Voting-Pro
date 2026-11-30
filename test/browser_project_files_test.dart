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

  test('Browser mask history updates replace the old IndexedDB snapshot',
      () async {
    final directory = await projectDirectory();
    final path = '${directory.path}/mutable_cutout.png.history';
    final file = projectFile(path);

    await file.writeAsBytes([1, 2, 3]);
    await persistBrowserFiles({path});

    await file.writeAsBytes([4, 5, 6, 7]);
    markBrowserFileDirty(path);
    await persistBrowserFiles({path});

    await file.delete();
    await restoreBrowserFiles([path]);
    expect(await projectFile(path).readAsBytes(), [4, 5, 6, 7]);

    await removeBrowserFiles({path});
    await projectFile(path).delete();
  });
}
