class ExportNote {
  final String title, html;
  ExportNote(this.title, this.html);
}

class ExportSection {
  final String category, title, description;
  final List<ExportNote> notes;
  ExportSection(this.category, this.title, this.description, this.notes);
  String get heading => '$category — $title';
}

class ExportOptions {
  String docTitle;
  bool titlePage, toc, serif;
  ExportOptions({this.docTitle = 'StudyPro Notes', this.titlePage = true, this.toc = true, this.serif = false});
}
