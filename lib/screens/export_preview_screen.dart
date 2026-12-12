import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../core/theme.dart';
import '../export/docx_builder.dart';
import '../export/export_models.dart';
import '../export/html_builder.dart';

class ExportPreviewScreen extends StatefulWidget {
  final List<ExportSection> sections;
  final ExportOptions options;
  const ExportPreviewScreen({super.key, required this.sections, required this.options});
  @override
  State<ExportPreviewScreen> createState() => _S();
}

class _S extends State<ExportPreviewScreen> {
  String? html;
  List<String> missing = [];
  InAppWebViewController? ctl;

  @override
  void initState() {
    super.initState();
    buildExportHtml(widget.sections, widget.options).then((r) { if (mounted) setState(() { html = r.$1; missing = r.$2; }); });
  }

  Future<void> _busy(String msg, Future<void> Function() f) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => AlertDialog(content: Row(children: [const CircularProgressIndicator(), const SizedBox(width: 16), Text(msg)])));
    try {
      await f();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _pdf() => _busy('Creating PDF…', () async {
        final fmt = PdfPageFormat.a4.copyWith(marginTop: 0, marginBottom: 0, marginLeft: 0, marginRight: 0);
        final bytes = await Printing.convertHtml(html: html!, format: fmt);
        await Printing.sharePdf(bytes: bytes, filename: 'StudyPro_notes.pdf');
      });

  Future<void> _docx() async {
    final b = DocxBuilder();
    await _busy('Creating DOCX…', () async {
      final bytes = await b.build(widget.sections, widget.options);
      final f = File('${(await getTemporaryDirectory()).path}/StudyPro_notes.docx');
      await f.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(f.path)]);
    });
    if (b.warnings.isNotEmpty && mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Some content was changed in DOCX'),
          content: Text(b.warnings.map((w) => '• $w').join('\n')),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Preview'), backgroundColor: C.navy, foregroundColor: Colors.white,
          actions: [
            IconButton(tooltip: 'System print / Save as PDF', icon: const Icon(Icons.print), onPressed: () => ctl?.printCurrentPage()),
            IconButton(tooltip: 'DOCX', icon: const Icon(Icons.description), onPressed: html == null ? null : _docx),
            IconButton(tooltip: 'PDF', icon: const Icon(Icons.picture_as_pdf), onPressed: html == null ? null : _pdf),
          ],
        ),
        body: html == null
            ? const Center(child: CircularProgressIndicator())
            : Column(children: [
                if (missing.isNotEmpty)
                  Container(
                    width: double.infinity, color: Colors.red.shade100, padding: const EdgeInsets.all(8),
                    child: Text('Offline assets missing (run ./build_editor.sh): ${missing.join(', ')}', style: const TextStyle(fontSize: 12)),
                  ),
                Expanded(child: InAppWebView(initialData: InAppWebViewInitialData(data: html!), onWebViewCreated: (c) => ctl = c)),
              ]),
      );
}
