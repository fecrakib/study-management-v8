import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../core/theme.dart';
import '../data/backup.dart';
import '../data/providers.dart';
import '../services/notification_service.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _S();
}

class _S extends ConsumerState<ProfileScreen> {
  final intervals = TextEditingController(), goal = TextEditingController();
  bool remindOn = false;
  TimeOfDay remindAt = const TimeOfDay(hour: 20, minute: 0);

  @override
  void initState() {
    super.initState();
    final db = ref.read(dbProvider);
    db.getSetting('intervals', '1,3,7,15').then((v) => intervals.text = v);
    db.getSetting('goalMin', '120').then((v) => goal.text = v);
    db.getSetting('remindOn', '0').then((v) { if (mounted) setState(() => remindOn = v == '1'); });
    db.getSetting('remindTime', '20:00').then((v) {
      final p = v.split(':');
      if (mounted) setState(() => remindAt = TimeOfDay(hour: int.tryParse(p[0]) ?? 20, minute: int.tryParse(p.length > 1 ? p[1] : '0') ?? 0));
    });
  }

  void _msg(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _save() async {
    final ok = RegExp(r'^\s*\d+(\s*,\s*\d+)*\s*$').hasMatch(intervals.text);
    if (!ok || int.tryParse(goal.text.trim()) == null) return _msg('Intervals like 1,3,7,15 and a number for the goal, please.');
    final db = ref.read(dbProvider);
    await db.setSetting('intervals', intervals.text.replaceAll(' ', ''));
    await db.setSetting('goalMin', goal.text.trim());
    _msg('Saved. New intervals apply to topics you complete from now on.');
  }

  Future<void> _applyReminder(bool on, TimeOfDay t) async {
    final db = ref.read(dbProvider);
    if (on && !await NotificationService.requestPermission()) {
      _msg('Notification permission was not granted. Allow it in phone Settings > Apps > StudyPro.');
      return;
    }
    setState(() { remindOn = on; remindAt = t; });
    await db.setSetting('remindOn', on ? '1' : '0');
    await db.setSetting('remindTime', '${t.hour}:${t.minute.toString().padLeft(2, '0')}');
    if (on) {
      await NotificationService.scheduleDaily(t.hour, t.minute);
      if (!mounted) return;
      _msg('Daily reminder set for ${t.format(context)}.');
    } else {
      await NotificationService.cancel();
    }
  }

  Future<void> _backup() async {
    try {
      final f = await createBackup(ref.read(dbProvider));
      await Share.shareXFiles([XFile(f.path)]);
    } catch (e) {
      _msg('Backup failed: $e');
    }
  }

  Future<void> _restore() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['zip']);
    final path = r?.files.single.path;
    if (path == null || !mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: const Text('All current data will be replaced by the backup. A safety copy of your current data is saved first (app storage, backups folder).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(context, true), child: const Text('Restore')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final db = ref.read(dbProvider);
      final safety = await createBackup(db, persistent: true);
      await db.close();
      await restoreBackup(path);
      if (!mounted) return;
      await showDialog(
        context: context, barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: const Text('Restore complete'),
          content: Text('Please close and reopen the app.\nSafety copy: ${File(safety.path).path}'),
          actions: [TextButton(onPressed: () => exit(0), child: const Text('Close app'))],
        ),
      );
    } catch (e) {
      _msg('Restore failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Profile & settings'), backgroundColor: C.navy, foregroundColor: Colors.white),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Study', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          TextField(controller: goal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Daily study goal (minutes)')),
          TextField(controller: intervals, decoration: const InputDecoration(labelText: 'Revision intervals in days (e.g. 1,3,7,15)')),
          const SizedBox(height: 10),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: C.navy), onPressed: _save, child: const Text('Save settings')),
          const Divider(height: 40),
          const Text('Daily reminder', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          SwitchListTile(title: const Text('Remind me to study every day'), value: remindOn, onChanged: (v) => _applyReminder(v, remindAt)),
          ListTile(
            leading: const Icon(Icons.access_time, color: C.teal),
            title: const Text('Reminder time'),
            subtitle: Text(remindAt.format(context)),
            onTap: () async {
              final t = await showTimePicker(context: context, initialTime: remindAt);
              if (t != null) await _applyReminder(remindOn, t);
            },
          ),
          const Divider(height: 40),
          const Text('Data safety', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          ListTile(leading: const Icon(Icons.backup, color: C.teal), title: const Text('Create backup (ZIP)'), subtitle: const Text('Database, notes, questions, images, PDFs, settings'), onTap: _backup),
          ListTile(leading: const Icon(Icons.restore, color: C.teal), title: const Text('Restore from backup'), onTap: _restore),
        ]),
      );
}
