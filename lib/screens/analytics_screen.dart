import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/providers.dart';

class Stats {
  final List<int> minutes; // last 7 days, oldest first
  final List<String> labels;
  final int sessions, quizTotal, quizCorrect, goal;
  Stats(this.minutes, this.labels, this.sessions, this.quizTotal, this.quizCorrect, this.goal);
}

final analyticsProvider = FutureProvider.autoDispose<Stats>((ref) async {
  final db = ref.watch(dbProvider);
  final n = DateTime.now(), today = DateTime(n.year, n.month, n.day);
  final from = today.subtract(const Duration(days: 6));
  final ss = await db.sessionsSince(from);
  final mins = List.filled(7, 0);
  for (final s in ss) {
    final d = DateTime(s.startedAt.year, s.startedAt.month, s.startedAt.day).difference(from).inDays;
    if (d >= 0 && d < 7) mins[d] += s.durationSec ~/ 60;
  }
  const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final res = await db.allResults();
  return Stats(mins, [for (var k = 0; k < 7; k++) wd[from.add(Duration(days: k)).weekday - 1]], ss.length, res.length, res.where((r) => r.correct).length,
      int.tryParse(await db.getSetting('goalMin', '120')) ?? 120);
});

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(analyticsProvider);
    final cats = ref.watch(catStatsProvider).value ?? [];
    final total = cats.fold<int>(0, (a, c) => a + c.total), done = cats.fold<int>(0, (a, c) => a + c.done);
    Widget card(String t, String v) => Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: C.teal)), Text(t, style: const TextStyle(fontSize: 12))]))));
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics'), backgroundColor: C.navy, foregroundColor: Colors.white),
      body: st.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (s) {
          final maxM = s.minutes.fold<int>(1, (a, b) => b > a ? b : a);
          final week = s.minutes.fold<int>(0, (a, b) => a + b);
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(analyticsProvider),
            child: ListView(padding: const EdgeInsets.all(14), children: [
              Row(children: [card('Today (min)', '${s.minutes.last} / ${s.goal}'), card('This week', '${week ~/ 60}h ${week % 60}m')]),
              Row(children: [card('Topics done', '$done / $total'), card('Quiz accuracy', s.quizTotal == 0 ? '–' : '${(100 * s.quizCorrect / s.quizTotal).round()}%')]),
              const SizedBox(height: 10),
              const Text('Study time, last 7 days (min)', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SizedBox(
                height: 150,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (var k = 0; k < 7; k++)
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text('${s.minutes[k]}', style: const TextStyle(fontSize: 11)),
                        Container(margin: const EdgeInsets.symmetric(horizontal: 6), height: 100 * s.minutes[k] / maxM + 2, decoration: BoxDecoration(color: C.gold, borderRadius: BorderRadius.circular(6))),
                        Text(s.labels[k], style: const TextStyle(fontSize: 11)),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 12),
              Text('${s.sessions} focus sessions in the last 7 days · ${s.quizTotal} quiz answers recorded', style: const TextStyle(color: Colors.grey)),
            ]),
          );
        },
      ),
    );
  }
}
