import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../widgets/dialogs.dart';
import 'note_editor_screen.dart';

class NotesScreen extends ConsumerWidget {
  final Topic topic;
  const NotesScreen({super.key, required this.topic});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(dbProvider);
    final notes = ref.watch(notesProvider(topic.id));
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.gold, foregroundColor: C.navy,
        icon: const Icon(Icons.note_add), label: const Text('Note'),
        onPressed: () async {
          final r = await askNameDesc(context, 'New note');
          if (r == null) return;
          final n = await db.addNote(topic.id, r.$1);
          if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => NoteEditorScreen(note: n)));
        },
      ),
      body: notes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (l) => l.isEmpty
            ? const Center(child: Text('No notes yet. Tap + Note.'))
            : ListView(padding: const EdgeInsets.all(12), children: [
                for (final n in l)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.description, color: C.teal),
                      title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Edited ${n.updatedAt.toLocal().toString().substring(0, 16)}'),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NoteEditorScreen(note: n))),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          if (await confirmDelete(context, '“${n.title}”', 'This note will be permanently removed.')) await db.deleteNote(n.id);
                        },
                      ),
                    ),
                  ),
              ]),
      ),
    );
  }
}
