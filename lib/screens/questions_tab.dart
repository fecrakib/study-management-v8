import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../widgets/dialogs.dart';

class QuestionsTab extends ConsumerWidget {
  final Topic topic;
  const QuestionsTab({super.key, required this.topic});

  Future<void> _edit(BuildContext context, WidgetRef ref, [Question? q]) async {
    final t = TextEditingController(text: q?.title), a = TextEditingController(text: q?.answer);
    final x = TextEditingController(text: q?.explanation), s = TextEditingController(text: q?.source);
    final y = TextEditingController(text: q?.examYear?.toString() ?? '');
    var pyq = q?.isPyq ?? false, imp = q?.importance ?? 1;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(q == null ? 'New question' : 'Edit question'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: t, maxLines: 3, minLines: 1, decoration: const InputDecoration(labelText: 'Question')),
              TextField(controller: a, maxLines: 4, minLines: 1, decoration: const InputDecoration(labelText: 'Answer')),
              TextField(controller: x, maxLines: 4, minLines: 1, decoration: const InputDecoration(labelText: 'Explanation')),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Previous year question'), value: pyq, onChanged: (v) => set(() => pyq = v)),
              if (pyq) ...[
                TextField(controller: s, decoration: const InputDecoration(labelText: 'Source / exam name')),
                TextField(controller: y, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Exam year')),
              ],
              DropdownButton<int>(
                value: imp, isExpanded: true,
                items: const [DropdownMenuItem(value: 0, child: Text('Importance: Low')), DropdownMenuItem(value: 1, child: Text('Importance: Medium')), DropdownMenuItem(value: 2, child: Text('Importance: High'))],
                onChanged: (v) => set(() => imp = v ?? 1),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok != true || t.text.trim().isEmpty) return;
    final db = ref.read(dbProvider);
    final year = pyq ? int.tryParse(y.text.trim()) : null;
    if (q == null) {
      await db.addQuestion(QuestionsCompanion.insert(
        topicId: topic.id, title: t.text.trim(), answer: Value(a.text.trim()), explanation: Value(x.text.trim()),
        source: Value(pyq ? s.text.trim() : ''), examYear: Value(year), importance: Value(imp), isPyq: Value(pyq)));
    } else {
      await db.updateQuestion(q.id, QuestionsCompanion(
        title: Value(t.text.trim()), answer: Value(a.text.trim()), explanation: Value(x.text.trim()),
        source: Value(pyq ? s.text.trim() : ''), examYear: Value(year), importance: Value(imp), isPyq: Value(pyq)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(dbProvider);
    final qs = ref.watch(questionsProvider(topic.id));
    const imps = ['Low', 'Medium', 'High'];
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.gold, foregroundColor: C.navy,
        icon: const Icon(Icons.add), label: const Text('Question'),
        onPressed: () => _edit(context, ref),
      ),
      body: qs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (l) => l.isEmpty
            ? const Center(child: Text('No questions yet.'))
            : ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), children: [
                for (final q in l)
                  Card(
                    child: ExpansionTile(
                      title: Text(q.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Wrap(spacing: 6, children: [
                        if (q.isPyq) Chip(visualDensity: VisualDensity.compact, label: Text('PYQ ${q.source} ${q.examYear ?? ''}'.trim()), backgroundColor: C.lightGold),
                        Chip(visualDensity: VisualDensity.compact, label: Text(imps[q.importance])),
                      ]),
                      trailing: IconButton(
                        icon: Icon(q.isBookmarked ? Icons.bookmark : Icons.bookmark_border, color: C.gold),
                        onPressed: () => db.setBookmark(q.id, !q.isBookmarked),
                      ),
                      childrenPadding: const EdgeInsets.all(14),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (q.answer.isNotEmpty) Text('Answer: ${q.answer}'),
                        if (q.explanation.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Explanation: ${q.explanation}')),
                        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          TextButton(onPressed: () => _edit(context, ref, q), child: const Text('Edit')),
                          TextButton(
                            onPressed: () async {
                              if (await confirmDelete(context, 'this question', 'This cannot be undone.')) await db.deleteQuestion(q.id);
                            },
                            child: const Text('Delete', style: TextStyle(color: Colors.red)),
                          ),
                        ]),
                      ],
                    ),
                  ),
              ]),
      ),
    );
  }
}
