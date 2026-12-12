import 'dart:convert';
import 'package:flutter/services.dart';
import 'export_models.dart';

String _e(String s) => const HtmlEscape().convert(s);

const _tpl = r'''<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<style>__FONTS__</style><style>__KCSS__</style>
<style>
@page{size:A4;margin:20mm 18mm 22mm 18mm;
 @top-center{content:"__TITLE__";font:9pt __FAM__;color:#6b7c85}
 @bottom-center{content:counter(page);font:10pt __FAM__;color:#062B3D}}
__FIRST__
html{-webkit-print-color-adjust:exact;print-color-adjust:exact}
body{font-family:'__LAT__','__BN__',__GEN__;font-size:12pt;line-height:1.6;color:#111;margin:0 auto;max-width:800px;padding:12px}
@media print{body{max-width:none;padding:0}}
h1,h2,h3{color:#062B3D;break-after:avoid}
.tt{font-size:20pt;border-bottom:3px solid #D6A51D;padding-bottom:4px;margin:0 0 8px}
.topic{break-before:page}.topic.f{break-before:auto}
.titlepage{text-align:center;padding-top:30vh;break-after:page}.titlepage h1{font-size:34pt;color:#075B64}
.toc{break-after:page}.toc a{color:#062B3D;text-decoration:none}
.desc{color:#456;font-style:italic}.nt{font-weight:700;color:#075B64;margin:14px 0 4px}
table{border-collapse:collapse;width:100%;margin:8px 0}td,th{border:1px solid #888;padding:5px;vertical-align:top}th{background:#FFF0C9}tr{break-inside:avoid}
img{max-width:100%;height:auto;break-inside:avoid}
blockquote{border-left:4px solid #D6A51D;margin:8px 0;padding-left:12px;color:#345}
pre{background:#f3f3f3;padding:8px;border-radius:6px;white-space:pre-wrap;break-inside:avoid;font-size:10pt}code{font-family:monospace}
hr{border:0;border-top:2px solid #D6A51D}mark{padding:0 2px}
</style></head><body>__BODY__
<script>__KJS__</script>
<script>document.querySelectorAll('[data-latex]').forEach(function(el){try{katex.render(el.getAttribute('data-latex'),el,{throwOnError:false})}catch(e){}});</script>
</body></html>''';

/// Returns the combined HTML and a list of missing offline assets (fonts / KaTeX), if any.
Future<(String, List<String>)> buildExportHtml(List<ExportSection> sections, ExportOptions o) async {
  final missing = <String>[];
  Future<String> text(String p) async {
    try { return await rootBundle.loadString(p); } catch (_) { missing.add(p); return ''; }
  }

  Future<String> face(String fam, String file, int w, String st) async {
    try {
      final d = await rootBundle.load('assets/fonts/$file');
      return "@font-face{font-family:'$fam';font-weight:$w;font-style:$st;src:url(data:font/woff2;base64,${base64Encode(d.buffer.asUint8List())}) format('woff2')}";
    } catch (_) {
      missing.add(file);
      return '';
    }
  }

  final f = o.serif ? 'serif' : 'sans';
  final fonts = [
    await face('XBn', 'noto-$f-bengali-bengali-400-normal.woff2', 400, 'normal'),
    await face('XBn', 'noto-$f-bengali-bengali-700-normal.woff2', 700, 'normal'),
    await face('XLa', 'noto-$f-latin-400-normal.woff2', 400, 'normal'),
    await face('XLa', 'noto-$f-latin-700-normal.woff2', 700, 'normal'),
    await face('XLa', 'noto-$f-latin-400-italic.woff2', 400, 'italic'),
  ].join();

  final b = StringBuffer();
  final date = DateTime.now().toIso8601String().substring(0, 10);
  if (o.titlePage) b.write('<section class="titlepage"><h1>${_e(o.docTitle)}</h1><p>$date</p><p>${sections.length} topics</p></section>');
  if (o.toc) {
    b.write('<section class="toc"><h2>Table of Contents</h2><ol>');
    for (var i = 0; i < sections.length; i++) { b.write('<li><a href="#t$i">${_e(sections[i].heading)}</a></li>'); }
    b.write('</ol></section>');
  }
  for (var i = 0; i < sections.length; i++) {
    final s = sections[i];
    final first = i == 0 && !o.titlePage && !o.toc;
    b.write('<section class="topic${first ? ' f' : ''}" id="t$i"><h1 class="tt">${_e(s.heading)}</h1>');
    if (s.description.isNotEmpty) b.write('<p class="desc">${_e(s.description)}</p>');
    for (final n in s.notes) {
      if (s.notes.length > 1) b.write('<div class="nt">${_e(n.title)}</div>');
      b.write(n.html);
    }
    b.write('</section>');
  }
  final title = o.docTitle.replaceAll(r'\', r'\\').replaceAll('"', r'\"').replaceAll('\n', ' ');
  final fam = o.serif ? "'XLa','XBn',serif" : "'XLa','XBn',sans-serif";
  final html = _tpl
      .replaceAll('__FONTS__', fonts)
      .replaceAll('__KCSS__', await text('assets/export/katex_inline.css'))
      .replaceAll('__KJS__', await text('assets/export/katex.min.js'))
      .replaceAll('__TITLE__', title)
      .replaceAll('__FAM__', fam)
      .replaceAll('__FIRST__', o.titlePage ? '@page :first{@top-center{content:none}@bottom-center{content:none}}' : '')
      .replaceAll('__LAT__', 'XLa')
      .replaceAll('__BN__', 'XBn')
      .replaceAll('__GEN__', o.serif ? 'serif' : 'sans-serif')
      .replaceAll('__BODY__', b.toString());
  return (html, missing);
}
