import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators, StringExpressionOperators;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/providers.dart';
import 'file_viewer_screen.dart';
import 'note_editor_screen.dart';
import 'topic_screen.dart';

class _Hit {
  final IconData icon;
  final String kind, title;
  final VoidCallback? onTap;
  _Hit(this.icon, this.kind, this.title, this.onTap);
}

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _S();
}

class _S extends ConsumerState<SearchScreen> {
  List<_Hit> hits = [];
  String last = '';

  void _go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  Future<void> _search(String q) async {
    q = q.trim();
    last = q;
    if (q.isEmpty) return setState(() => hits = []);
    final db = ref.read(dbProvider), p = '%$q%';
    final out = <_Hit>[];
    for (final c in await (db.select(db.categories)..where((x) => x.name.like(p) | x.description.like(p))..limit(20)).get()) {
      out.add(_Hit(Icons.folder, 'Category', c.name, null));
    }
    for (final t in await (db.select(db.topics)..where((x) => x.title.like(p) | x.description.like(p))..limit(30)).get()) {
      out.add(_Hit(Icons.menu_book, 'Topic', t.title, () => _go(TopicScreen(topic: t))));
    }
    for (final n in await (db.select(db.notes)..where((x) => x.title.like(p) | x.html.like(p))..limit(30)).get()) {
      out.add(_Hit(Icons.description, 'Note', n.title, () => _go(NoteEditorScreen(note: n))));
    }
    for (final x in await (db.select(db.questions)..where((y) => y.title.like(p) | y.answer.like(p) | y.source.like(p))..limit(30)).get()) {
      out.add(_Hit(Icons.help_outline, 'Question', x.title, () async {
        final t = await (db.select(db.topics)..where((z) => z.id.equals(x.topicId))).getSingleOrNull();
        if (t != null && mounted) _go(TopicScreen(topic: t));
      }));
    }
    for (final f in await (db.select(db.libraryFiles)..where((y) => y.name.like(p) | y.category.like(p) | y.examName.like(p))..limit(30)).get()) {
      out.add(_Hit(Icons.attach_file, 'File', f.name, () => _go(FileViewerScreen(file: f))));
    }
    if (mounted && q == last) setState(() => hits = out);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: C.navy, foregroundColor: Colors.white,
          title: TextField(autofocus: true, style: const TextStyle(color: Colors.white), cursorColor: C.gold, decoration: const InputDecoration(hintText: 'Search everything…', hintStyle: TextStyle(color: Colors.white54), border: InputBorder.none), onChanged: _search),
        ),
        body: hits.isEmpty
            ? const Center(child: Text('Searches categories, topics, notes, questions and files.'))
            : ListView(children: [for (final h in hits) ListTile(leading: Icon(h.icon, color: C.teal), title: Text(h.title, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text(h.kind), onTap: h.onTap)]),
      );
}
