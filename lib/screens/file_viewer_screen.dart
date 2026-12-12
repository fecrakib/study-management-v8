import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdfrx/pdfrx.dart';
import '../core/theme.dart';
import '../data/database.dart';

class FileViewerScreen extends StatelessWidget {
  final LibraryFile file;
  const FileViewerScreen({super.key, required this.file});
  @override
  Widget build(BuildContext context) {
    Widget body;
    if (!File(file.path).existsSync()) {
      body = const Center(child: Text('File is missing from storage.'));
    } else if (file.type == 'pdf') {
      body = PdfViewer.file(file.path);
    } else if (file.type == 'svg') {
      body = InteractiveViewer(maxScale: 8, child: Center(child: SvgPicture.file(File(file.path))));
    } else {
      body = InteractiveViewer(maxScale: 8, child: Center(child: Image.file(File(file.path))));
    }
    return Scaffold(appBar: AppBar(title: Text(file.name), backgroundColor: C.navy, foregroundColor: Colors.white), body: body);
  }
}
