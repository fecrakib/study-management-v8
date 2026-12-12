import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../widgets/dialogs.dart';
import 'topic_screen.dart';

class TopicListScreen extends ConsumerWidget {
  final CatStat cat;
  const TopicListScreen({super.key, required this.cat});
  static const labels = ['Not started', 'Learning', 'Completed'];
  static const colors = [Colors.grey, Colors.orange, Colors.green];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(dbProvider);
    final topics = ref.watch(topicsProvider(cat.id));
    return Scaffold(
      appBar: AppBar(title: Text(cat.name), backgroundColor: C.navy, foregroundColor: Colors.white),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.gold, foregroundColor: C.navy,
        icon: const Icon(Icons.add), label: const Text('Topic'),
        onPressed: () async {
          final r = await askNameDesc(context, 'New topic');
          if (r != null) await db.addTopic(cat.id, r.$1, r.$2);
        },
      ),
      body: topics.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) => list.isEmpty
            ? const Center(child: Text('No topics yet. Tap + Topic.'))
            : ReorderableListView.builder(
                padding: const EdgeInsets.only(bottom: 90),
                itemCount: list.length,
                onReorder: (o, n) {
                  final l = [...list];
                  if (n > o) n -= 1;
                  l.insert(n, l.removeAt(o));
                  db.reorder(l);
                },
                itemBuilder: (_, i) {
                  final t = list[i];
                  return Card(
                    key: ValueKey(t.id),
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    child: ListTile(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TopicScreen(topic: t))),
                      leading: IconButton(
                        tooltip: 'Change status',
                        icon: Icon(t.status == 2 ? Icons.check_circle : Icons.circle_outlined, color: colors[t.status]),
                        onPressed: () => db.setStatus(t.id, (t.status + 1) % 3),
                      ),
                      title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(labels[t.status] + (t.description.isEmpty ? '' : ' · ${t.description}')),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          icon: Icon(t.isFavourite ? Icons.star : Icons.star_border, color: C.gold),
                          onPressed: () => db.setFav(t.id, !t.isFavourite),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (v) async {
                            if (v == 'edit') {
                              final r = await askNameDesc(context, 'Edit topic', name: t.title, desc: t.description);
                              if (r != null) await db.editTopic(t.id, r.$1, r.$2);
                            } else if (await confirmDelete(context, '“${t.title}”', 'Its notes and attachments will be removed too.')) {
                              await db.deleteTopic(t.id);
                            }
                          },
                          itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'del', child: Text('Delete'))],
                        ),
                        const SizedBox(width: 24),
                      ]),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
