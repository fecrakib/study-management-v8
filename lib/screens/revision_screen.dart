import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/providers.dart';

class RevisionScreen extends ConsumerWidget {
  const RevisionScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(dbProvider);
    final list = ref.watch(revisionsProvider);
    final n = DateTime.now(), today = DateTime(n.year, n.month, n.day);
    return Scaffold(
      appBar: AppBar(title: const Text('Revision schedule'), backgroundColor: C.navy, foregroundColor: Colors.white),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (l) => l.isEmpty
            ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No revisions yet. Mark a topic “Completed” and revisions are scheduled automatically.', textAlign: TextAlign.center)))
            : ListView(padding: const EdgeInsets.all(12), children: [
                for (final (r, title) in l)
                  Card(
                    child: ListTile(
                      leading: Icon(r.dueDate.isAfter(today) ? Icons.schedule : Icons.notifications_active, color: r.dueDate.isAfter(today) ? C.teal : Colors.deepOrange),
                      title: Text(title),
                      subtitle: Text('Day ${r.intervalDays} revision · ${r.dueDate.isAfter(today) ? 'due ${r.dueDate.toString().substring(0, 10)}' : 'DUE NOW'}'),
                      trailing: IconButton(icon: const Icon(Icons.check_circle_outline), tooltip: 'Mark revised', onPressed: () => db.completeRevision(r.id)),
                    ),
                  ),
              ]),
      ),
    );
  }
}
