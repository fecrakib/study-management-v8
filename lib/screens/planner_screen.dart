import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/providers.dart';
import '../widgets/dialogs.dart';

class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(dbProvider);
    final items = ref.watch(planProvider);
    String fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(title: const Text('Study planner'), backgroundColor: C.navy, foregroundColor: Colors.white),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.gold, foregroundColor: C.navy,
        icon: const Icon(Icons.add), label: const Text('Plan'),
        onPressed: () async {
          final r = await askNameDesc(context, 'New plan item');
          if (r == null || !context.mounted) return;
          final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 30)), lastDate: DateTime.now().add(const Duration(days: 730)));
          if (d != null) await db.addPlan(r.$1, d);
        },
      ),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (l) => l.isEmpty
            ? const Center(child: Text('Nothing planned yet.'))
            : ListView(padding: const EdgeInsets.only(bottom: 90), children: [
                for (final p in l)
                  CheckboxListTile(
                    value: p.done,
                    onChanged: (v) => db.setPlanDone(p.id, v ?? false),
                    title: Text(p.title, style: TextStyle(decoration: p.done ? TextDecoration.lineThrough : null)),
                    subtitle: Text(fmt(p.planDate)),
                    secondary: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => db.deletePlan(p.id)),
                  ),
              ]),
      ),
    );
  }
}
