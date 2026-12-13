// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;
import 'dart:io' show Directory, File;
import 'dart:typed_data';

import 'package:file/memory.dart';
import 'package:sembast/blob.dart';
import 'package:sembast/sembast.dart';
import 'package:sembast_web/sembast_web.dart';

final _files = MemoryFileSystem();
final _store = StoreRef<String, Blob>('files');
final _persisted = <String>{};
Future<Database> _database() =>
    databaseFactoryWeb.openDatabase('voting-pro-files');
File projectFile(String path) => _files.file(path);
Future<Directory> projectDirectory() =>
    _files.directory('/voting_pro_project').create(recursive: true);
Future<Directory> cutoutDirectory() => projectDirectory();

Future<void> restoreBrowserFiles(Iterable<String> paths) async {
  final db = await _database();
  await projectDirectory();
  for (final path in paths) {
    final blob = await _store.record(path).get(db);
    if (blob != null) {
      await projectFile(path).writeAsBytes(blob.bytes);
      _persisted.add(path);
    }
  }
}

Future<void> persistBrowserFiles(Set<String> paths) async {
  final pending = paths.difference(_persisted);
  if (pending.isEmpty) return;
  final db = await _database();
  await db.transaction((txn) async {
    for (final path in pending) {
      await _store
          .record(path)
          .put(txn, Blob(await projectFile(path).readAsBytes()));
    }
  });
  _persisted.addAll(pending);
}

Future<void> removeBrowserFiles(Set<String> obsolete) async {
  if (obsolete.isEmpty) return;
  final db = await _database();
  await db.transaction((txn) async {
    for (final path in obsolete) {
      await _store.record(path).delete(txn);
    }
  });
  _persisted.removeAll(obsolete);
}

Future<void> pruneBrowserProjectFiles(Set<String> retained) async {
  final db = await _database();
  final owned = RegExp(
    r'^/voting_pro_project/(?:'
    r'voting_pro_cutout_[0-9]+\.png(?:\.history)?|'
    r'custom_font_[0-9]+\.(?:ttf|otf)|'
    r'(?:snapshot_[A-Za-z]+_|inline_original_[ab]_|side_[ab]_)[0-9]+\.[a-z0-9]+'
    r')$',
  );
  final keys = await _store.findKeys(db);
  await removeBrowserFiles({
    for (final key in keys)
      if (owned.hasMatch(key) && !retained.contains(key)) key,
  });
}

void downloadPoster(Uint8List bytes, String name) {
  final url = html.Url.createObjectUrlFromBlob(html.Blob([bytes], 'image/png'));
  final anchor = html.AnchorElement(href: url)..download = name;
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  Timer(const Duration(minutes: 1), () => html.Url.revokeObjectUrl(url));
}
