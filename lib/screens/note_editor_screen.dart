import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../data/database.dart';
import '../data/providers.dart';

class NoteEditorScreen extends ConsumerStatefulWidget {
  final Note note;
  const NoteEditorScreen({super.key, required this.note});
  @override
  ConsumerState<NoteEditorScreen> createState() => _S();
}

class _S extends ConsumerState<NoteEditorScreen> {
  InAppWebViewController? c;
  Timer? _t;
  String? _pending;

  Future<void> _save(String snap) async {
    final m = jsonDecode(snap) as Map<String, dynamic>;
    await ref.read(dbProvider).saveNote(widget.note.id, m['html'] as String, m['json'] as String);
  }

  Future<void> _flush() async {
    _t?.cancel();
    final r = c == null ? null : await c!.evaluateJavascript(source: 'api.getAll()');
    if (r is String) await _save(r);
  }

  Future<void> run(String name, [Object? arg]) => c?.evaluateJavascript(source: 'api.run(${jsonEncode(name)}, ${jsonEncode(arg)})') ?? Future.value();

  Future<void> _math() async {
    final t = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('LaTeX formula'),
        content: TextField(controller: t, autofocus: true, decoration: const InputDecoration(hintText: r'a^2+b^2=c^2, \frac{a}{b}, \sqrt{x}')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, t.text.trim()), child: const Text('Insert')),
        ],
      ),
    );
    if (v != null && v.isNotEmpty) run('math', v);
  }

  Future<void> _image() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f == null) return;
    final ext = f.path.split('.').last.toLowerCase();
    final mime = ext == 'jpg' ? 'jpeg' : (ext == 'svg' ? 'svg+xml' : ext);
    run('image', 'data:image/$mime;base64,${base64Encode(await f.readAsBytes())}');
  }

  Widget _b(IconData i, String tip, VoidCallback f) => IconButton(icon: Icon(i, color: C.navy), tooltip: tip, onPressed: f);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _flush();
        if (context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.note.title), backgroundColor: C.navy, foregroundColor: Colors.white),
        body: Column(children: [
          Container(
            color: C.lightGold,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _b(Icons.undo, 'Undo', () => run('undo')), _b(Icons.redo, 'Redo', () => run('redo')),
                _b(Icons.format_bold, 'Bold', () => run('bold')), _b(Icons.format_italic, 'Italic', () => run('italic')),
                _b(Icons.format_underlined, 'Underline', () => run('underline')),
                TextButton(onPressed: () => run('h1'), child: const Text('H1')),
                TextButton(onPressed: () => run('h2'), child: const Text('H2')),
                TextButton(onPressed: () => run('h3'), child: const Text('H3')),
                _b(Icons.format_list_bulleted, 'Bullets', () => run('bullet')), _b(Icons.format_list_numbered, 'Numbered', () => run('ordered')),
                _b(Icons.format_align_left, 'Left', () => run('left')), _b(Icons.format_align_center, 'Center', () => run('center')),
                _b(Icons.format_align_right, 'Right', () => run('right')),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.format_size, color: C.navy),
                  onSelected: (s) => run('fontSize', s),
                  itemBuilder: (_) => [for (final s in ['12px', '14px', '16px', '20px', '24px', '30px']) PopupMenuItem(value: s, child: Text(s))],
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.format_color_text, color: C.navy),
                  onSelected: (s) => run('color', s),
                  itemBuilder: (_) => const [PopupMenuItem(value: '#062B3D', child: Text('Navy')), PopupMenuItem(value: '#C62828', child: Text('Red')), PopupMenuItem(value: '#1565C0', child: Text('Blue')), PopupMenuItem(value: '#2E7D32', child: Text('Green'))],
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.border_color, color: C.navy),
                  onSelected: (s) => run('highlight', s),
                  itemBuilder: (_) => const [PopupMenuItem(value: '#FFF0C9', child: Text('Gold')), PopupMenuItem(value: '#C8F7C5', child: Text('Green')), PopupMenuItem(value: '#FFD6D6', child: Text('Pink'))],
                ),
                _b(Icons.table_chart, 'Table', () => run('table')),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.table_rows, color: C.navy),
                  onSelected: (s) => run(s),
                  itemBuilder: (_) => const [PopupMenuItem(value: 'addRow', child: Text('Add row')), PopupMenuItem(value: 'addCol', child: Text('Add column')), PopupMenuItem(value: 'delTable', child: Text('Delete table'))],
                ),
                _b(Icons.functions, 'Math (LaTeX)', _math), _b(Icons.image, 'Image', _image),
                _b(Icons.format_quote, 'Quote', () => run('quote')), _b(Icons.code, 'Code', () => run('code')),
                _b(Icons.horizontal_rule, 'Divider', () => run('hr')),
              ]),
            ),
          ),
          Expanded(
            child: InAppWebView(
              initialFile: 'assets/editor/index.html',
              initialSettings: InAppWebViewSettings(javaScriptEnabled: true, allowFileAccessFromFileURLs: true, allowUniversalAccessFromFileURLs: true, transparentBackground: false),
              onWebViewCreated: (ctl) {
                c = ctl;
                ctl.addJavaScriptHandler(
                  handlerName: 'onChange',
                  callback: (a) {
                    _pending = a.first as String;
                    _t?.cancel();
                    _t = Timer(const Duration(milliseconds: 700), () => _save(_pending!));
                    return null;
                  },
                );
              },
              onLoadStop: (ctl, _) async {
                if (widget.note.json.isNotEmpty) await ctl.evaluateJavascript(source: 'api.setContent(${jsonEncode(widget.note.json)})');
              },
            ),
          ),
        ]),
      ),
    );
  }
}
