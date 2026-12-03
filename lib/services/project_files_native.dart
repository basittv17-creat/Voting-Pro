import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

File projectFile(String path) => File(path);
Future<Directory> projectDirectory() async {
  final support = await getApplicationSupportDirectory();
  return Directory('${support.path}/voting_pro_project')
      .create(recursive: true);
}

Future<Directory> cutoutDirectory() => getApplicationDocumentsDirectory();
Future<void> restoreBrowserFiles(Iterable<String> paths) async {}
Future<void> persistBrowserFiles(Set<String> paths) async {}
Future<void> removeBrowserFiles(Set<String> paths) async {}
Future<void> pruneBrowserCustomFonts(Set<String> retainedPaths) async {}
void downloadPoster(Uint8List bytes, String name) =>
    throw UnsupportedError('Browser download');
