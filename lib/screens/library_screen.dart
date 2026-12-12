import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/database.dart';
import '../data/file_store.dart';
import '../data/providers.dart';
import '../widgets/dialogs.dart';
import 'file_viewer_screen.dart';

IconData fileIcon(String t) => t == 'pdf' ? Icons.picture_as_pdf : Icons.image;
String fileSub(LibraryFile f) => [
      f.type.toUpperCase(), fmtSize(f.sizeBytes),
      if (f.category.isNotEmpty) f.category,
      if (f.examName.isNotEmpty) f.examName + (f.examYear != null ? ' ${f.examYear}' : ''),
    ].join(' · ');

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});
  @override
  ConsumerState<LibraryScreen> createState() => _L();
}

class _L extends ConsumerState<LibraryScreen> {
  String q = '';

  Future<void> _meta(LibraryFile f) async {
    final n = TextEditingController(text: f.name), c = TextEditingController(text: f.category);
    final e = TextEditingController(text: f.examName), y = TextEditingController(text: f.examYear?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('File details'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: n, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: c, decoration: const InputDecoration(labelText: 'Category (e.g. Previous Year Questions)')),
            TextField(controller: e, decoration: const InputDecoration(labelText: 'Exam name')),
            TextField(controller: y, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Exam year')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && n.text.trim().isNotEmpty) {
      await ref.read(dbProvider).updateLibraryMeta(f.id, n.text.trim(), c.text.trim(), e.text.trim(), int.tryParse(y.text.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.read(dbProvider);
    final files = ref.watch(libraryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Digital Library'), backgroundColor: C.navy, foregroundColor: Colors.white),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.gold, foregroundColor: C.navy,
        icon: const Icon(Icons.upload_file), label: const Text('Import'),
        onPressed: () => importFiles(db),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search name, category, exam…', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => q = v.toLowerCase()),
          ),
        ),
        Expanded(
          child: files.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (all) {
              final l = all.where((f) => '${f.name} ${f.category} ${f.examName} ${f.examYear ?? ''}'.toLowerCase().contains(q)).toList();
              if (l.isEmpty) return const Center(child: Text('No files. Tap Import.'));
              return ListView(padding: const EdgeInsets.only(bottom: 90), children: [
                for (final f in l)
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    child: ListTile(
                      leading: Icon(fileIcon(f.type), color: f.type == 'pdf' ? Colors.red : C.teal, size: 32),
                      title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(fileSub(f)),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FileViewerScreen(file: f))),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') {
                            await _meta(f);
                          } else if (await confirmDelete(context, '“${f.name}”', 'The file is removed from storage and from every topic it is attached to.')) {
                            await db.deleteLibraryFile(f.id);
                            await removeFromDisk(f.path);
                          }
                        },
                        itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Rename / details')), PopupMenuItem(value: 'del', child: Text('Delete'))],
                      ),
                    ),
                  ),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}
