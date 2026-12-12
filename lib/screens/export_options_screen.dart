import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/providers.dart';
import '../export/export_loader.dart';
import '../export/export_models.dart';
import 'export_preview_screen.dart';

class ExportOptionsScreen extends ConsumerStatefulWidget {
  final List<int> topicIds;
  const ExportOptionsScreen({super.key, required this.topicIds});
  @override
  ConsumerState<ExportOptionsScreen> createState() => _S();
}

class _S extends ConsumerState<ExportOptionsScreen> {
  List<ExportSection>? sections;
  final o = ExportOptions();
  late final title = TextEditingController(text: o.docTitle);

  @override
  void initState() {
    super.initState();
    loadSections(ref.read(dbProvider), widget.topicIds).then((s) { if (mounted) setState(() => sections = s); });
  }

  @override
  Widget build(BuildContext context) {
    final s = sections;
    return Scaffold(
      appBar: AppBar(title: const Text('Order & options'), backgroundColor: C.navy, foregroundColor: Colors.white),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.navy, minimumSize: const Size.fromHeight(48)),
            onPressed: s == null || s.isEmpty ? null : () {
              o.docTitle = title.text.trim().isEmpty ? 'StudyPro Notes' : title.text.trim();
              Navigator.push(context, MaterialPageRoute(builder: (_) => ExportPreviewScreen(sections: s, options: o)));
            },
            child: const Text('Preview'),
          ),
        ),
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(children: [
                  TextField(controller: title, decoration: const InputDecoration(labelText: 'Document title')),
                  SwitchListTile(dense: true, title: const Text('Title page'), value: o.titlePage, onChanged: (v) => setState(() => o.titlePage = v)),
                  SwitchListTile(dense: true, title: const Text('Table of contents'), value: o.toc, onChanged: (v) => setState(() => o.toc = v)),
                  SegmentedButton<bool>(
                    segments: const [ButtonSegment(value: false, label: Text('Noto Sans')), ButtonSegment(value: true, label: Text('Noto Serif'))],
                    selected: {o.serif},
                    onSelectionChanged: (v) => setState(() => o.serif = v.first),
                  ),
                  const Padding(padding: EdgeInsets.only(top: 10), child: Text('Drag to reorder topics', style: TextStyle(fontWeight: FontWeight.w600))),
                ]),
              ),
              Expanded(
                child: ReorderableListView(
                  onReorder: (a, b) => setState(() { if (b > a) b--; s.insert(b, s.removeAt(a)); }),
                  children: [
                    for (final x in s)
                      ListTile(
                        key: ValueKey(x),
                        leading: const Icon(Icons.drag_handle),
                        title: Text(x.title),
                        subtitle: Text('${x.category} · ${x.notes.length} note(s)${x.notes.isEmpty ? ' — no notes yet' : ''}'),
                      ),
                  ],
                ),
              ),
            ]),
    );
  }
}
