import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/database.dart';
import '../data/providers.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});
  @override
  ConsumerState<QuizScreen> createState() => _S();
}

class _S extends ConsumerState<QuizScreen> {
  List<Question>? pool;
  int i = 0, ok = 0, bad = 0;
  bool reveal = false;

  Future<void> _start(String mode) async {
    final db = ref.read(dbProvider);
    var qs = (await db.select(db.questions).get()).where((q) => q.answer.trim().isNotEmpty).toList();
    if (mode == 'wrong') {
      final latest = <int, bool>{};
      for (final r in await db.allResults()) { latest[r.questionId] = r.correct; }
      qs = qs.where((q) => latest[q.id] == false).toList();
    } else if (mode == 'high') {
      qs = qs.where((q) => q.importance == 2).toList();
    }
    if (qs.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No matching questions with answers yet.')));
      return;
    }
    qs.shuffle();
    setState(() { pool = qs; i = 0; ok = 0; bad = 0; reveal = false; });
  }

  Future<void> _answer(bool correct) async {
    await ref.read(dbProvider).addQuizResult(pool![i].id, correct);
    setState(() { correct ? ok++ : bad++; i++; reveal = false; });
  }

  Widget _mode(String label, IconData ic, String m) => Card(child: ListTile(leading: Icon(ic, color: C.teal), title: Text(label), onTap: () => _start(m)));

  @override
  Widget build(BuildContext context) {
    Widget body;
    final p = pool;
    if (p == null) {
      body = ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Self-check practice: read the question, recall, reveal the answer, then mark yourself.', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 12),
        _mode('All questions', Icons.quiz, 'all'),
        _mode('Wrong answers only', Icons.error_outline, 'wrong'),
        _mode('High importance', Icons.priority_high, 'high'),
      ]);
    } else if (i >= p.length) {
      body = Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.emoji_events, size: 64, color: C.gold),
          Text('Score: $ok / ${p.length}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          Text('$bad to review — they appear under “Wrong answers only”.'),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => setState(() => pool = null), child: const Text('Done')),
        ]),
      );
    } else {
      final q = p[i];
      body = ListView(padding: const EdgeInsets.all(16), children: [
        LinearProgressIndicator(value: i / p.length, color: C.gold, backgroundColor: C.lightGold),
        const SizedBox(height: 6),
        Text('Question ${i + 1} of ${p.length}'),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(q.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)))),
        if (!reveal) FilledButton(style: FilledButton.styleFrom(backgroundColor: C.navy), onPressed: () => setState(() => reveal = true), child: const Text('Show answer')),
        if (reveal) ...[
          Card(color: C.lightGold, child: Padding(padding: const EdgeInsets.all(16), child: Text('${q.answer}${q.explanation.isEmpty ? '' : '\n\n${q.explanation}'}', style: const TextStyle(color: C.navy)))),
          Row(children: [
            Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => _answer(false), child: const Text('Got it wrong'))),
            const SizedBox(width: 12),
            Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.green), onPressed: () => _answer(true), child: const Text('Got it right'))),
          ]),
        ],
      ]);
    }
    return Scaffold(appBar: AppBar(title: const Text('Practice'), backgroundColor: C.navy, foregroundColor: Colors.white), body: body);
  }
}
