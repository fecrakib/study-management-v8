import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';
import 'database.dart';

Future<Directory> _docs() => getApplicationDocumentsDirectory();

/// Zips the SQLite database (notes, questions, settings, embedded images) and the library files (PDFs, images).
Future<File> createBackup(AppDb db, {bool persistent = false}) async {
  await db.customStatement('PRAGMA wal_checkpoint(FULL)');
  final docs = await _docs();
  final dbf = File('${docs.path}/studypro.sqlite');
  if (!dbf.existsSync()) throw 'Database file not found';
  final ts = DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
  final dir = persistent ? (Directory('${docs.path}/backups')..createSync(recursive: true)) : await getTemporaryDirectory();
  final out = File('${dir.path}/${persistent ? 'pre_restore' : 'StudyPro_backup'}_$ts.zip');
  final meta = File('${(await getTemporaryDirectory()).path}/meta.json')..writeAsStringSync(jsonEncode({'app': 'studypro', 'schema': db.schemaVersion, 'created': ts}));
  final enc = ZipFileEncoder()..create(out.path);
  await enc.addFile(dbf, 'studypro.sqlite');
  await enc.addFile(meta, 'meta.json');
  final lib = Directory('${docs.path}/library');
  if (lib.existsSync()) {
    for (final f in lib.listSync().whereType<File>()) { await enc.addFile(f, 'library/${f.uri.pathSegments.last}'); }
  }
  enc.close();
  return out;
}

/// Replaces current data with the backup. The caller must have confirmed with the user and closed [db].
/// A safety copy of the current data is made first by the caller (see createBackup(persistent: true)).
Future<void> restoreBackup(String zipPath) async {
  final docs = await _docs();
  final tmp = Directory('${docs.path}/_restore_tmp');
  if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  await extractFileToDisk(zipPath, tmp.path);
  final sqlite = File('${tmp.path}/studypro.sqlite');
  if (!sqlite.existsSync()) {
    tmp.deleteSync(recursive: true);
    throw 'This is not a StudyPro backup (studypro.sqlite missing).';
  }
  for (final s in ['', '-wal', '-shm']) {
    final f = File('${docs.path}/studypro.sqlite$s');
    if (f.existsSync()) f.deleteSync();
  }
  sqlite.copySync('${docs.path}/studypro.sqlite');
  final lib = Directory('${docs.path}/library');
  if (lib.existsSync()) lib.deleteSync(recursive: true);
  lib.createSync(recursive: true);
  final src = Directory('${tmp.path}/library');
  if (src.existsSync()) {
    for (final f in src.listSync().whereType<File>()) { f.copySync('${lib.path}/${f.uri.pathSegments.last}'); }
  }
  tmp.deleteSync(recursive: true);
  final fix = AppDb();
  await fix.fixLibraryPaths(lib.path);
  await fix.close();
}
