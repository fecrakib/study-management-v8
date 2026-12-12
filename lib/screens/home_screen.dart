import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/providers.dart';
import '../core/theme.dart';
import '../widgets/tile.dart';
import 'analytics_screen.dart';
import 'library_screen.dart';
import 'planner_screen.dart';
import 'quiz_screen.dart';
import 'revision_screen.dart';
import 'search_screen.dart';
import 'timer_screen.dart';
import 'topics_screen.dart';

// Goal card reads real counts from the database. Other cards are still placeholders.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(catStatsProvider).value ?? [];
    final total = cats.fold<int>(0, (a, c) => a + c.total), done = cats.fold<int>(0, (a, c) => a + c.done);
    final pct = total == 0 ? 0.0 : done / total;
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.navy, C.teal])),
      child: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            const Icon(Icons.school, color: C.gold, size: 44),
            const SizedBox(width: 10),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(TextSpan(children: [
                TextSpan(text: 'Study', style: TextStyle(color: Colors.white)),
                TextSpan(text: 'Pro', style: TextStyle(color: C.gold)),
              ]), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              Text('Smart Study Manager', style: TextStyle(color: Colors.white70)),
            ])),
            IconButton(onPressed: () {}, icon: const Icon(Icons.notifications, color: Colors.white)),
            IconButton(onPressed: () {}, icon: const Icon(Icons.settings, color: Colors.white)),
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF0A3B4D), C.teal])),
            child: const Row(children: [
              Expanded(child: Text('“Dream Big,\nStudy Smart!”', style: TextStyle(color: C.gold, fontSize: 24, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic))),
              Icon(Icons.auto_stories, color: C.gold, size: 64),
            ]),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(20)),
            child: Column(children: [
              Row(children: [
                const Icon(Icons.track_changes, color: Colors.deepOrange, size: 40),
                const SizedBox(width: 10),
                Expanded(child: Text('Today’s Goal\n$done / $total Topics', style: const TextStyle(color: C.navy, fontWeight: FontWeight.w800))),
                Chip(label: Text('${(pct * 100).round()}%'), backgroundColor: C.lightGold),
              ]),
              ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: pct, minHeight: 9, color: C.gold, backgroundColor: C.lightGold)),
            ]),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 2.2,
            children: [
              PastelTile(title: 'Topics', sub: '(Study)', icon: Icons.menu_book, bg: const Color(0xFFDDEBFB), fg: Colors.blue, onTap: () => _go(context, const TopicsScreen())),
              PastelTile(title: 'Practice', sub: '(MCQ)', icon: Icons.checklist, bg: const Color(0xFFDFF3E3), fg: Colors.green, onTap: () => _go(context, const QuizScreen())),
              PastelTile(title: 'Library', sub: '(PDF/Image)', icon: Icons.folder, bg: const Color(0xFFE6DEF8), fg: Colors.deepPurple, onTap: () => _go(context, const LibraryScreen())),
              PastelTile(title: 'My Progress', icon: Icons.bar_chart, bg: const Color(0xFFFFE9C8), fg: Colors.orange, onTap: () => _go(context, const AnalyticsScreen())),
            ],
          ),
          const SizedBox(height: 14),
          const Row(children: [
            Icon(Icons.menu_book, color: C.gold), SizedBox(width: 8),
            Text('Continue Learning', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            Spacer(), Text('View All →', style: TextStyle(color: Colors.white)),
          ]),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(18)),
            child: const Row(children: [
              Icon(Icons.storage, color: Colors.blue, size: 36), SizedBox(width: 12),
              Expanded(child: Text('Database Management System\nLast studied: 2 days ago', style: TextStyle(color: C.navy, fontWeight: FontWeight.w700))),
              CircleAvatar(backgroundColor: C.navy, child: Icon(Icons.play_arrow, color: Colors.white)),
            ]),
          ),
          const SizedBox(height: 14),
          const Row(children: [
            Icon(Icons.bolt, color: C.gold), SizedBox(width: 6),
            Text('Quick Tools', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            _Q('Study Timer', Icons.alarm, const Color(0xFFDFF3E3), () => _go(context, const TimerScreen())), const SizedBox(width: 8),
            _Q('Study Plan', Icons.event, const Color(0xFFFFE0E0), () => _go(context, const PlannerScreen())), const SizedBox(width: 8),
            _Q('Reminder', Icons.notifications, const Color(0xFFF0DDF8), () => _go(context, const RevisionScreen())), const SizedBox(width: 8),
            _Q('Search', Icons.search, const Color(0xFFDDF0FB), () => _go(context, const SearchScreen())),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFDFF3E3), borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              const Icon(Icons.picture_as_pdf, color: Colors.red, size: 38), const SizedBox(width: 10),
              const Expanded(child: Text('New Resources Available!\nBPSC Previous Year Questions', style: TextStyle(color: C.navy, fontWeight: FontWeight.w700, fontSize: 13))),
              FilledButton(onPressed: () {}, style: FilledButton.styleFrom(backgroundColor: C.navy), child: const Text('View Now')),
            ]),
          ),
        ]),
      ),
    );
  }
}

void _go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

class _Q extends StatelessWidget {
  final String t;
  final IconData i;
  final Color c;
  final VoidCallback onTap;
  const _Q(this.t, this.i, this.c, this.onTap);
  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [Icon(i, color: C.navy), const SizedBox(height: 4), Text(t, style: const TextStyle(fontSize: 11, color: C.navy, fontWeight: FontWeight.w600))]),
          ),
        ),
      );
}
