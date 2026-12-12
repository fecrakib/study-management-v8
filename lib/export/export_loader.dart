import 'package:drift/drift.dart';
import '../data/database.dart';
import 'export_models.dart';

Future<List<ExportSection>> loadSections(AppDb db, List<int> topicIds) async {
  final out = <ExportSection>[];
  for (final id in topicIds) {
    final t = await (db.select(db.topics)..where((x) => x.id.equals(id))).getSingleOrNull();
    if (t == null) continue;
    final c = await (db.select(db.categories)..where((x) => x.id.equals(t.categoryId))).getSingle();
    final notes = await (db.select(db.notes)..where((n) => n.topicId.equals(id))..orderBy([(n) => OrderingTerm.asc(n.createdAt)])).get();
    out.add(ExportSection(c.name, t.title, t.description, [for (final n in notes) if (n.html.trim().isNotEmpty) ExportNote(n.title, n.html)]));
  }
  return out;
}
