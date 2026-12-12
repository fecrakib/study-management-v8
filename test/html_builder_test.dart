import 'package:flutter_test/flutter_test.dart';
import 'package:studypro/export/export_models.dart';
import 'package:studypro/export/html_builder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sections = [
    ExportSection('DBMS', 'ER Model', 'about <ER>', [ExportNote('n1', '<p>বাংলা text</p><table><tr><td>1</td></tr></table>')]),
    ExportSection('DBMS', 'Keys', '', [ExportNote('a', '<p data-latex="a^2+b^2=c^2"></p>'), ExportNote('b', '<p>second</p>')]),
  ];

  test('keeps note HTML (tables, Bengali, formulas) untouched and in order', () async {
    final (html, missing) = await buildExportHtml(sections, ExportOptions(docTitle: 'My "Notes"'));
    expect(missing, isA<List<String>>());
    expect(html, contains('<p>বাংলা text</p><table><tr><td>1</td></tr></table>'));
    expect(html, contains('data-latex="a^2+b^2=c^2"'));
    expect(html.indexOf('ER Model'), lessThan(html.indexOf('DBMS — Keys')));
    expect(html, contains('size:A4'));
  });

  test('escapes titles and descriptions, uses note headings only for multi-note topics', () async {
    final (html, _) = await buildExportHtml(sections, ExportOptions());
    expect(html, contains('about &lt;ER&gt;'));
    expect(html, isNot(contains('<div class="nt">n1</div>')));
    expect(html, contains('<div class="nt">b</div>'));
  });

  test('title page and table of contents are optional', () async {
    final (on, _) = await buildExportHtml(sections, ExportOptions());
    expect(on, contains('class="titlepage"'));
    expect(on, contains('Table of Contents'));
    final (off, _) = await buildExportHtml(sections, ExportOptions(titlePage: false, toc: false));
    expect(off, isNot(contains('class="titlepage"')));
    expect(off, isNot(contains('Table of Contents')));
    expect(off, contains('class="topic f"'));
  });
}
