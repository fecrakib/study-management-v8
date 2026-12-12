import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:archive/archive.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as hp;
import 'export_models.dart';

String _x(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
const _blockTags = {'p', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'ul', 'ol', 'li', 'table', 'blockquote', 'pre', 'hr', 'div', 'section', 'article'};

class _R {
  final bool b, i, u, s, mono;
  final String? color, fill;
  final int? sz;
  const _R({this.b = false, this.i = false, this.u = false, this.s = false, this.mono = false, this.color, this.fill, this.sz});
  _R copy({bool? b, bool? i, bool? u, bool? s, bool? mono, String? color, String? fill, int? sz}) => _R(
      b: b ?? this.b, i: i ?? this.i, u: u ?? this.u, s: s ?? this.s, mono: mono ?? this.mono,
      color: color ?? this.color, fill: fill ?? this.fill, sz: sz ?? this.sz);
  String xml() {
    final p = StringBuffer();
    if (mono) p.write('<w:rFonts w:ascii="Consolas" w:hAnsi="Consolas" w:cs="Consolas"/>');
    if (b) p.write('<w:b/><w:bCs/>');
    if (i) p.write('<w:i/><w:iCs/>');
    if (s) p.write('<w:strike/>');
    if (color != null) p.write('<w:color w:val="$color"/>');
    if (sz != null) p.write('<w:sz w:val="$sz"/><w:szCs w:val="$sz"/>');
    if (u) p.write('<w:u w:val="single"/>');
    if (fill != null) p.write('<w:shd w:val="clear" w:color="auto" w:fill="$fill"/>');
    return p.isEmpty ? '' : '<w:rPr>$p</w:rPr>';
  }
}

/// Converts the notes' HTML (Tiptap output) into an editable .docx. Anything that cannot be carried over
/// is replaced by a visible placeholder and added to [warnings] (never dropped silently).
class DocxBuilder {
  final warnings = <String>[];
  final _media = <String, Uint8List>{};
  final _imgRels = <String>[];
  final _nums = StringBuffer();
  int _numId = 2, _docPr = 1;

  Future<Uint8List> build(List<ExportSection> sections, ExportOptions o) async {
    final b = StringBuffer();
    const pb = '<w:p><w:r><w:br w:type="page"/></w:r></w:p>';
    if (o.titlePage) {
      b.write(_p(_r(o.docTitle, const _R(b: true, sz: 64)), jc: 'center', before: 4000));
      b.write(_p(_r(DateTime.now().toIso8601String().substring(0, 10), const _R(sz: 28)), jc: 'center'));
      b.write(pb);
    }
    if (o.toc) {
      b.write(_p(_r('Table of Contents', const _R(b: true, sz: 36))));
      b.write('<w:p><w:fldSimple w:instr="TOC \\o &quot;1-2&quot; \\h \\z \\u"><w:r><w:t>Right-click here and choose “Update Field” to build the table of contents.</w:t></w:r></w:fldSimple></w:p>');
      b.write(pb);
    }
    var first = true;
    for (final s in sections) {
      b.write(_p(_r(s.heading), style: 'Heading1', pageBreakBefore: !first));
      first = false;
      if (s.description.isNotEmpty) b.write(_p(_r(s.description, const _R(i: true))));
      for (final n in s.notes) {
        if (s.notes.length > 1) b.write(_p(_r(n.title, const _R(b: true, color: '075B64'))));
        b.write(await _blockChildren(hp.parseFragment(n.html).nodes, 0, false));
      }
    }
    final doc = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document $_ns><w:body>$b'
        '<w:sectPr><w:headerReference w:type="default" r:id="rIdHdr"/><w:footerReference w:type="default" r:id="rIdFtr"/>'
        '<w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1417" w:right="1417" w:bottom="1417" w:left="1417" w:header="709" w:footer="709" w:gutter="0"/></w:sectPr></w:body></w:document>';
    const rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
    final ar = Archive();
    void add(String n, String c) { final d = utf8.encode(c); ar.addFile(ArchiveFile(n, d.length, d)); }
    const xh = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
    add('[Content_Types].xml', '$xh<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Default Extension="png" ContentType="image/png"/><Default Extension="jpeg" ContentType="image/jpeg"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
        '<Override PartName="/word/numbering.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.numbering+xml"/>'
        '<Override PartName="/word/header1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.header+xml"/>'
        '<Override PartName="/word/footer1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/></Types>');
    add('_rels/.rels', '$xh<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="$rel/officeDocument" Target="word/document.xml"/></Relationships>');
    add('word/_rels/document.xml.rels', '$xh<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rIdSty" Type="$rel/styles" Target="styles.xml"/><Relationship Id="rIdNum" Type="$rel/numbering" Target="numbering.xml"/>'
        '<Relationship Id="rIdHdr" Type="$rel/header" Target="header1.xml"/><Relationship Id="rIdFtr" Type="$rel/footer" Target="footer1.xml"/>${_imgRels.join()}</Relationships>');
    add('word/document.xml', doc);
    add('word/styles.xml', _styles(o.serif));
    add('word/numbering.xml', _numbering());
    add('word/header1.xml', '$xh<w:hdr $_ns>${_p(_r(o.docTitle, const _R(sz: 18, color: '6B7C85')), jc: 'center')}</w:hdr>');
    add('word/footer1.xml', '$xh<w:ftr $_ns><w:p><w:pPr><w:jc w:val="center"/></w:pPr><w:fldSimple w:instr="PAGE"><w:r><w:t>1</w:t></w:r></w:fldSimple></w:p></w:ftr>');
    _media.forEach((n, bytes) => ar.addFile(ArchiveFile(n, bytes.length, bytes)));
    return Uint8List.fromList(ZipEncoder().encode(ar)!);
  }

  static const _ns = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"';

  String _styles(bool serif) {
    String h(String id, String name, int sz, String col, int lvl) =>
        '<w:style w:type="paragraph" w:styleId="$id"><w:name w:val="$name"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/><w:pPr><w:keepNext/><w:spacing w:before="240" w:after="120"/><w:outlineLvl w:val="$lvl"/></w:pPr><w:rPr><w:b/><w:bCs/><w:color w:val="$col"/><w:sz w:val="$sz"/><w:szCs w:val="$sz"/></w:rPr></w:style>';
    final f = serif ? 'Cambria' : 'Calibri';
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:styles $_ns><w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="$f" w:hAnsi="$f" w:cs="Nirmala UI" w:eastAsia="$f"/><w:sz w:val="23"/><w:szCs w:val="23"/><w:lang w:val="en-US" w:bidi="bn-BD"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:after="120" w:line="300" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>'
        '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style>'
        '${h('Heading1', 'heading 1', 36, '062B3D', 0)}${h('Heading2', 'heading 2', 30, '075B64', 1)}${h('Heading3', 'heading 3', 26, '075B64', 2)}${h('Heading4', 'heading 4', 24, '075B64', 3)}'
        '<w:style w:type="paragraph" w:styleId="Quote"><w:name w:val="Quote"/><w:basedOn w:val="Normal"/><w:pPr><w:pBdr><w:left w:val="single" w:sz="24" w:space="8" w:color="D6A51D"/></w:pBdr><w:ind w:left="567"/></w:pPr><w:rPr><w:i/><w:iCs/><w:color w:val="334455"/></w:rPr></w:style>'
        '<w:style w:type="paragraph" w:styleId="Code"><w:name w:val="Code"/><w:basedOn w:val="Normal"/><w:pPr><w:shd w:val="clear" w:color="auto" w:fill="F3F3F3"/><w:spacing w:after="0" w:line="240" w:lineRule="auto"/></w:pPr><w:rPr><w:rFonts w:ascii="Consolas" w:hAnsi="Consolas" w:cs="Consolas"/><w:sz w:val="20"/></w:rPr></w:style>'
        '<w:style w:type="table" w:styleId="TableGrid"><w:name w:val="Table Grid"/><w:tblPr><w:tblBorders><w:top w:val="single" w:sz="4" w:space="0" w:color="888888"/><w:left w:val="single" w:sz="4" w:space="0" w:color="888888"/><w:bottom w:val="single" w:sz="4" w:space="0" w:color="888888"/><w:right w:val="single" w:sz="4" w:space="0" w:color="888888"/><w:insideH w:val="single" w:sz="4" w:space="0" w:color="888888"/><w:insideV w:val="single" w:sz="4" w:space="0" w:color="888888"/></w:tblBorders><w:tblCellMar><w:left w:w="80" w:type="dxa"/><w:right w:w="80" w:type="dxa"/></w:tblCellMar></w:tblPr></w:style></w:styles>';
  }

  String _numbering() {
    String abs(int id, bool bullet) {
      final l = StringBuffer();
      for (var i = 0; i < 6; i++) {
        l.write('<w:lvl w:ilvl="$i"><w:start w:val="1"/><w:numFmt w:val="${bullet ? 'bullet' : 'decimal'}"/><w:lvlText w:val="${bullet ? '•' : '%${i + 1}.'}"/><w:lvlJc w:val="left"/><w:pPr><w:ind w:left="${720 * (i + 1)}" w:hanging="360"/></w:pPr></w:lvl>');
      }
      return '<w:abstractNum w:abstractNumId="$id">$l</w:abstractNum>';
    }
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:numbering $_ns>${abs(0, true)}${abs(1, false)}<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>$_nums</w:numbering>';
  }

  String _r(String t, [_R rp = const _R()]) => '<w:r>${rp.xml()}<w:t xml:space="preserve">${_x(t)}</w:t></w:r>';

  String _p(String runs, {String? style, String? jc, int? numId, int ilvl = 0, bool pageBreakBefore = false, int? before, int? indentLeft}) {
    final p = StringBuffer();
    if (style != null) p.write('<w:pStyle w:val="$style"/>');
    if (pageBreakBefore) p.write('<w:pageBreakBefore/>');
    if (numId != null) p.write('<w:numPr><w:ilvl w:val="$ilvl"/><w:numId w:val="$numId"/></w:numPr>');
    if (before != null) p.write('<w:spacing w:before="$before"/>');
    if (indentLeft != null) p.write('<w:ind w:left="$indentLeft"/>');
    if (jc != null) p.write('<w:jc w:val="$jc"/>');
    return '<w:p>${p.isEmpty ? '' : '<w:pPr>$p</w:pPr>'}$runs</w:p>';
  }

  Future<String> _blockChildren(List<dom.Node> nodes, int lvl, bool quote) async {
    final out = StringBuffer();
    final inl = <dom.Node>[];
    Future<void> flush() async {
      if (inl.isEmpty) return;
      if (!inl.every((n) => n is dom.Text && n.text.trim().isEmpty)) {
        final runs = StringBuffer();
        for (final n in inl) { runs.write(await _inline(n, const _R())); }
        out.write(_p(runs.toString(), style: quote ? 'Quote' : null));
      }
      inl.clear();
    }
    for (final n in nodes) {
      if (n is dom.Element && _blockTags.contains(n.localName)) {
        await flush();
        out.write(await _block(n, lvl, quote));
      } else {
        inl.add(n);
      }
    }
    await flush();
    return out.toString();
  }

  Future<String> _inlineAll(dom.Element e) async {
    final sb = StringBuffer();
    for (final c in e.nodes) { sb.write(await _inline(c, const _R())); }
    return sb.toString();
  }

  Future<String> _block(dom.Element e, int lvl, bool quote) async {
    final t = e.localName!;
    if (RegExp(r'^h[1-6]$').hasMatch(t)) {
      final n = (int.parse(t[1]) + 1).clamp(2, 4);
      return _p(await _inlineAll(e), style: 'Heading$n', jc: _jc(e));
    }
    switch (t) {
      case 'p':
        return _p(await _inlineAll(e), jc: _jc(e), style: quote ? 'Quote' : null);
      case 'ul':
      case 'ol':
        return _list(e, lvl, t == 'ol');
      case 'table':
        return _table(e);
      case 'blockquote':
        return _blockChildren(e.nodes, lvl, true);
      case 'pre':
        return e.text.trimRight().split('\n').map((l) => _p(_r(l, const _R(mono: true)), style: 'Code')).join();
      case 'hr':
        return '<w:p><w:pPr><w:pBdr><w:bottom w:val="single" w:sz="8" w:space="1" w:color="D6A51D"/></w:pBdr></w:pPr></w:p>';
      default:
        return _blockChildren(e.nodes, lvl, quote);
    }
  }

  Future<String> _list(dom.Element e, int lvl, bool ordered) async {
    var numId = 1;
    if (ordered) {
      numId = _numId++;
      _nums.write('<w:num w:numId="$numId"><w:abstractNumId w:val="1"/><w:lvlOverride w:ilvl="0"><w:startOverride w:val="1"/></w:lvlOverride></w:num>');
    }
    final ilvl = lvl.clamp(0, 5);
    final out = StringBuffer();
    for (final li in e.children.where((c) => c.localName == 'li')) {
      var first = true;
      for (final c in li.nodes) {
        if (c is dom.Element && (c.localName == 'ul' || c.localName == 'ol')) {
          out.write(await _list(c, lvl + 1, c.localName == 'ol'));
        } else if (c is dom.Element && c.localName == 'p') {
          out.write(_p(await _inlineAll(c), numId: first ? numId : null, ilvl: ilvl, indentLeft: first ? null : 720 * (ilvl + 1)));
          first = false;
        } else {
          if (c is dom.Text && c.text.trim().isEmpty) continue;
          out.write(_p(await _inline(c, const _R()), numId: first ? numId : null, ilvl: ilvl));
          first = false;
        }
      }
    }
    return out.toString();
  }

  Future<String> _table(dom.Element t) async {
    final rows = t.querySelectorAll('tr');
    if (rows.isEmpty) return '';
    int span(dom.Element c) => int.tryParse(c.attributes['colspan'] ?? '1') ?? 1;
    var cols = 1;
    for (final r in rows) {
      final n = r.children.where((c) => c.localName == 'td' || c.localName == 'th').fold<int>(0, (a, c) => a + span(c));
      if (n > cols) cols = n;
    }
    final w = 9000 ~/ cols;
    final b = StringBuffer('<w:tbl><w:tblPr><w:tblStyle w:val="TableGrid"/><w:tblW w:w="9000" w:type="dxa"/><w:tblLayout w:type="fixed"/></w:tblPr><w:tblGrid>${'<w:gridCol w:w="$w"/>' * cols}</w:tblGrid>');
    for (final r in rows) {
      b.write('<w:tr>');
      for (final c in r.children.where((c) => c.localName == 'td' || c.localName == 'th')) {
        final sp = span(c);
        if ((int.tryParse(c.attributes['rowspan'] ?? '1') ?? 1) > 1 && !warnings.contains(_rowspanWarn)) warnings.add(_rowspanWarn);
        var inner = await _blockChildren(c.nodes, 0, false);
        if (inner.isEmpty) inner = '<w:p/>';
        b.write('<w:tc><w:tcPr><w:tcW w:w="${w * sp}" w:type="dxa"/>${sp > 1 ? '<w:gridSpan w:val="$sp"/>' : ''}${c.localName == 'th' ? '<w:shd w:val="clear" w:color="auto" w:fill="FFF0C9"/>' : ''}</w:tcPr>$inner</w:tc>');
      }
      b.write('</w:tr>');
    }
    return '$b</w:tbl><w:p/>';
  }

  static const _rowspanWarn = 'Merged table rows (rowspan) are not preserved in DOCX.';

  Future<String> _inline(dom.Node n, _R rp) async {
    if (n is dom.Text) return n.text.isEmpty ? '' : _r(n.text.replaceAll(RegExp(r'\s*\n\s*'), ' '), rp);
    if (n is! dom.Element) return '';
    switch (n.localName) {
      case 'br':
        return '<w:r><w:br/></w:r>';
      case 'img':
        return _img(n);
      case 'strong':
      case 'b':
        rp = rp.copy(b: true);
      case 'em':
      case 'i':
        rp = rp.copy(i: true);
      case 'u':
        rp = rp.copy(u: true);
      case 's':
      case 'strike':
      case 'del':
        rp = rp.copy(s: true);
      case 'code':
        rp = rp.copy(mono: true, fill: 'EEEEEE');
      case 'mark':
        rp = rp.copy(fill: _color(_style(n, 'background-color')) ?? 'FFF59D');
      case 'a':
        rp = rp.copy(color: '1565C0', u: true);
      case 'span':
        if (n.attributes.containsKey('data-latex')) {
          return _r('\$${n.attributes['data-latex']}\$', rp.copy(mono: true, i: true)); // LaTeX kept as visible text
        }
        rp = rp.copy(color: _color(_style(n, 'color')), fill: _color(_style(n, 'background-color')), sz: _half(_style(n, 'font-size')));
    }
    final sb = StringBuffer();
    for (final c in n.nodes) { sb.write(await _inline(c, rp)); }
    return sb.toString();
  }

  Future<String> _img(dom.Element e) async {
    String ph(String t, String w) { if (!warnings.contains(w)) warnings.add(w); return _r('[$t]', const _R(i: true, color: 'C62828')); }
    final m = RegExp(r'^data:image/([a-zA-Z+.-]+);base64,(.*)$', dotAll: true).firstMatch(e.attributes['src'] ?? '');
    if (m == null) return ph('Image not included', 'An image that is not embedded (external link) was not included in DOCX.');
    var ext = m.group(1)!.toLowerCase();
    if (ext.contains('svg')) return ph('SVG image — see PDF version', 'SVG images cannot be embedded in DOCX (they are kept in the PDF).');
    try {
      var bytes = base64Decode(m.group(2)!);
      final codec = await ui.instantiateImageCodec(bytes);
      final img = (await codec.getNextFrame()).image;
      final w = img.width, h = img.height;
      if (ext == 'jpg') ext = 'jpeg';
      if (ext != 'png' && ext != 'jpeg') {
        bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
        ext = 'png';
      }
      img.dispose();
      codec.dispose();
      var cx = w * 9525, cy = h * 9525;
      const maxW = 5760000;
      if (cx > maxW) { cy = (cy * maxW / cx).round(); cx = maxW; }
      final id = _imgRels.length + 1, name = 'image$id.$ext', dp = _docPr++;
      _media['word/media/$name'] = Uint8List.fromList(bytes);
      _imgRels.add('<Relationship Id="rIdImg$id" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/$name"/>');
      return '<w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent cx="$cx" cy="$cy"/><wp:docPr id="$dp" name="Picture $dp"/><a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:pic><pic:nvPicPr><pic:cNvPr id="$dp" name="$name"/><pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed="rIdImg$id"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$cx" cy="$cy"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r>';
    } catch (_) {
      return ph('Image could not be read', 'An image could not be decoded and was not included in DOCX.');
    }
  }

  String? _style(dom.Element e, String prop) {
    for (final part in (e.attributes['style'] ?? '').split(';')) {
      final i = part.indexOf(':');
      if (i > 0 && part.substring(0, i).trim().toLowerCase() == prop) return part.substring(i + 1).trim().toLowerCase();
    }
    return null;
  }

  String? _jc(dom.Element e) {
    switch (_style(e, 'text-align')) {
      case 'center': return 'center';
      case 'right': return 'right';
      case 'justify': return 'both';
    }
    return null;
  }

  String? _color(String? v) {
    if (v == null) return null;
    final h = RegExp(r'^#([0-9a-f]{3}|[0-9a-f]{6})$').firstMatch(v);
    if (h != null) {
      final s = h.group(1)!;
      return (s.length == 3 ? s.split('').map((c) => '$c$c').join() : s).toUpperCase();
    }
    final r = RegExp(r'rgba?\((\d+)\s*,\s*(\d+)\s*,\s*(\d+)').firstMatch(v);
    if (r != null) return [1, 2, 3].map((i) => int.parse(r.group(i)!).toRadixString(16).padLeft(2, '0')).join().toUpperCase();
    return null;
  }

  int? _half(String? v) {
    if (v == null) return null;
    final px = RegExp(r'^([\d.]+)px$').firstMatch(v);
    if (px != null) return (double.parse(px.group(1)!) * 1.5).round();
    final pt = RegExp(r'^([\d.]+)pt$').firstMatch(v);
    return pt != null ? (double.parse(pt.group(1)!) * 2).round() : null;
  }
}
