import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'database.dart';

const allowedExt = ['pdf', 'png', 'jpg', 'jpeg', 'webp', 'svg'];

String fmtSize(int b) => b < 1024 ? '$b B' : b < 1048576 ? '${(b / 1024).toStringAsFixed(1)} KB' : '${(b / 1048576).toStringAsFixed(1)} MB';

/// Lets the user pick files, copies them into the app's private storage and records them in the library.
Future<List<LibraryFile>> importFiles(AppDb db) async {
  final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: allowedExt, allowMultiple: true);
  if (res == null) return [];
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/library')..createSync(recursive: true);
  final out = <LibraryFile>[];
  for (final f in res.files) {
    if (f.path == null) continue;
    final dest = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}_${f.name}';
    await File(f.path!).copy(dest);
    out.add(await db.addLibraryFile(f.name, dest, f.extension?.toLowerCase() ?? '', await File(dest).length()));
  }
  return out;
}

Future<void> removeFromDisk(String path) async {
  final f = File(path);
  if (await f.exists()) await f.delete();
}
