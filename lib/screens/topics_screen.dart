import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/providers.dart';
import '../widgets/dialogs.dart';
import 'topic_list_screen.dart';
import 'export_select_screen.dart';

class TopicsScreen extends ConsumerWidget {
  const TopicsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(dbProvider);
    final cats = ref.watch(catStatsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'), backgroundColor: C.navy, foregroundColor: Colors.white,
        actions: [IconButton(tooltip: 'Export PDF / DOCX', icon: const Icon(Icons.picture_as_pdf), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExportSelectScreen())))],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.gold, foregroundColor: C.navy,
        icon: const Icon(Icons.add), label: const Text('Category'),
        onPressed: () async {
          final r = await askNameDesc(context, 'New category');
          if (r != null) await db.addCategory(r.$1, r.$2);
        },
      ),
      body: cats.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) => list.isEmpty
            ? const Center(child: Text('No categories yet. Tap + Category.'))
            : ListView(padding: const EdgeInsets.all(14), children: [
                for (final c in list)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.folder, color: C.teal, size: 32),
                      title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (c.description.isNotEmpty) Text(c.description),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(value: c.progress, color: C.gold, backgroundColor: C.lightGold),
                        Text('${c.done}/${c.total} topics done'),
                      ]),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') {
                            final r = await askNameDesc(context, 'Edit category', name: c.name, desc: c.description);
                            if (r != null) await db.editCategory(c.id, r.$1, r.$2);
                          } else if (await confirmDelete(context, '“${c.name}”', 'This also deletes its ${c.total} topic(s). This cannot be undone.')) {
                            await db.deleteCategory(c.id);
                          }
                        },
                        itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'del', child: Text('Delete'))],
                      ),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TopicListScreen(cat: c))),
                    ),
                  ),
              ]),
      ),
    );
  }
}
