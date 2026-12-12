import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/database.dart';
import '../data/providers.dart';
import 'export_options_screen.dart';

class ExportSelectScreen extends ConsumerStatefulWidget {
  const ExportSelectScreen({super.key});
  @override
  ConsumerState<ExportSelectScreen> createState() => _S();
}

class _S extends ConsumerState<ExportSelectScreen> {
  List<Category> cats = [];
  Map<int, List<Topic>> byCat = {};
  final order = <int>[]; // selection order
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(dbProvider);
    cats = await db.select(db.categories).get();
    final ts = await (db.select(db.topics)..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])).get();
    byCat = {for (final c in cats) c.id: ts.where((t) => t.categoryId == c.id).toList()};
    if (mounted) setState(() => loading = false);
  }

  void _set(int id, bool on) { order.remove(id); if (on) order.add(id); }

  @override
  Widget build(BuildContext context) {
    final all = byCat.values.expand((l) => l).map((t) => t.id).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select topics'), backgroundColor: C.navy, foregroundColor: Colors.white,
        actions: [
          TextButton(onPressed: () => setState(() { order..clear()..addAll(all); }), child: const Text('Select all', style: TextStyle(color: C.gold))),
          TextButton(onPressed: () => setState(order.clear), child: const Text('Clear', style: TextStyle(color: C.gold))),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.navy, minimumSize: const Size.fromHeight(48)),
            onPressed: order.isEmpty ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => ExportOptionsScreen(topicIds: List.of(order)))),
            child: Text('Next (${order.length} selected)'),
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : cats.isEmpty
              ? const Center(child: Text('Nothing to export yet.'))
              : ListView(children: [
                  for (final c in cats)
                    Builder(builder: (_) {
                      final ids = byCat[c.id]!.map((t) => t.id).toList();
                      final n = ids.where(order.contains).length;
                      return ExpansionTile(
                        initiallyExpanded: true,
                        leading: Checkbox(
                          tristate: true,
                          value: ids.isEmpty ? false : n == ids.length ? true : n == 0 ? false : null,
                          onChanged: ids.isEmpty ? null : (_) => setState(() { for (final i in ids) { _set(i, n != ids.length); } }),
                        ),
                        title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        children: [
                          for (final t in byCat[c.id]!)
                            CheckboxListTile(
                              dense: true, value: order.contains(t.id), title: Text(t.title),
                              onChanged: (v) => setState(() => _set(t.id, v ?? false)),
                            ),
                        ],
                      );
                    }),
                ]),
    );
  }
}
