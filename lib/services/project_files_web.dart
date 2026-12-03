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

/// Removes persisted imported fonts only when no current, backup, undo, or
/// redo snapshot references them. Callers must supply the complete retained
/// set so browser storage is never pruned from a partial view of editor state.
Future<void> pruneBrowserCustomFonts(Set<String> retainedPaths) async {
  final db = await _database();
  final keys = await _store.findKeys(db);
  final obsolete = keys
      .where((path) =>
          RegExp(r'(?:^|/)custom_font_[0-9]+\\.(?:ttf|otf)
void downloadPoster(Uint8List bytes, String name) {
  final url = html.Url.createObjectUrlFromBlob(html.Blob([bytes], 'image/png'));
  final anchor = html.AnchorElement(href: url)..download = name;
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  Timer(const Duration(minutes: 1), () => html.Url.revokeObjectUrl(url));
}
).hasMatch(path) &&
          !retainedPaths.contains(path))
      .toSet();
  if (obsolete.isEmpty) return;

  await db.transaction((txn) async {
    for (final path in obsolete) {
      await _store.record(path).delete(txn);
    }
  });
  _persisted.removeAll(obsolete);
  for (final path in obsolete) {
    final file = projectFile(path);
    if (await file.exists()) await file.delete();
  }
}

void downloadPoster(Uint8List bytes, String name) {
  final url = html.Url.createObjectUrlFromBlob(html.Blob([bytes], 'image/png'));
  final anchor = html.AnchorElement(href: url)..download = name;
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  Timer(const Duration(minutes: 1), () => html.Url.revokeObjectUrl(url));
}
