import 'package:flutter/material.dart';

Future<(String, String)?> askNameDesc(BuildContext c, String title, {String name = '', String desc = ''}) {
  final n = TextEditingController(text: name), d = TextEditingController(text: desc);
  return showDialog<(String, String)>(
    context: c,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: n, autofocus: true, decoration: const InputDecoration(labelText: 'Title')),
        TextField(controller: d, decoration: const InputDecoration(labelText: 'Description'), maxLines: 2),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        FilledButton(onPressed: () { if (n.text.trim().isNotEmpty) Navigator.pop(c, (n.text.trim(), d.text.trim())); }, child: const Text('Save')),
      ],
    ),
  );
}

Future<bool> confirmDelete(BuildContext c, String what, String warn) async =>
    await showDialog<bool>(
      context: c,
      builder: (_) => AlertDialog(
        title: Text('Delete $what?'),
        content: Text(warn),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    ) ?? false;
