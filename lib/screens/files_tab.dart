import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/database.dart';
import '../data/file_store.dart';
import '../data/providers.dart';
import 'file_viewer_screen.dart';
import 'library_screen.dart';

class FilesTab extends ConsumerWidget {
  final Topic topic;
  const FilesTab({super.key, required this.topic});

  Future<void> _attach(BuildContext context, WidgetRef ref, List<(int, LibraryFile)> current) async {
    final db = ref.read(dbProvider);
    final have = current.map((e) => e.$2.id).toSet();
    final all = (await db.watchLibrary().first).where((f) => !have.contains(f.id)).toList();
    if (!context.mounted) return;
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          ListTile(
            leading: const Icon(Icons.upload_file, color: C.teal),
            title: const Text('Import new file and attach'),
            onTap: () async {
              Navigator.pop(ctx);
              for (final f in await importFiles(db)) { await db.attach(topic.id, f.id); }
            },
          ),
          const Divider(),
          if (all.isEmpty) const ListTile(title: Text('No other files in the library.')),
          for (final f in all)
            ListTile(
              leading: Icon(fileIcon(f.type)),
              title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(fileSub(f)),
              onTap: () { db.attach(topic.id, f.id); Navigator.pop(ctx); },
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(attachedProvider(topic.id));
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.gold, foregroundColor: C.navy,
        icon: const Icon(Icons.attach_file), label: const Text('Attach'),
        onPressed: () => _attach(context, ref, list.value ?? []),
      ),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (l) => l.isEmpty
            ? const Center(child: Text('No files attached.'))
            : ListView(padding: const EdgeInsets.all(12), children: [
                for (final (aid, f) in l)
                  Card(
                    child: ListTile(
                      leading: Icon(fileIcon(f.type), color: f.type == 'pdf' ? Colors.red : C.teal),
                      title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(fileSub(f)),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FileViewerScreen(file: f))),
                      trailing: IconButton(
                        tooltip: 'Detach (file stays in library)',
                        icon: const Icon(Icons.link_off),
                        onPressed: () => ref.read(dbProvider).detach(aid),
                      ),
                    ),
                  ),
              ]),
      ),
    );
  }
}
