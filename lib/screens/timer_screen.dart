import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/database.dart';
import '../data/providers.dart';

class TimerScreen extends ConsumerStatefulWidget {
  const TimerScreen({super.key});
  @override
  ConsumerState<TimerScreen> createState() => _S();
}

class _S extends ConsumerState<TimerScreen> {
  late final AppDb db = ref.read(dbProvider);
  int focusMin = 25, breakMin = 5, remaining = 25 * 60, pending = 0;
  bool focus = true, running = false;
  DateTime? startedAt;
  Timer? t;

  int get total => (focus ? focusMin : breakMin) * 60;

  void _start() {
    startedAt ??= DateTime.now();
    setState(() => running = true);
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() { remaining--; if (focus) pending++; });
      if (remaining <= 0) _finish();
    });
  }

  void _pause() { t?.cancel(); setState(() => running = false); }

  Future<void> _save() async {
    if (pending >= 60) await db.addSession(null, startedAt ?? DateTime.now(), pending);
    pending = 0;
    startedAt = null;
  }

  Future<void> _finish() async {
    t?.cancel();
    final wasFocus = focus;
    await _save();
    if (!mounted) return;
    setState(() { running = false; focus = !focus; remaining = total; });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(wasFocus ? 'Focus session saved. Take a break!' : 'Break over. Ready to focus?')));
  }

  Future<void> _reset() async {
    t?.cancel();
    await _save();
    setState(() { running = false; focus = true; remaining = focusMin * 60; });
  }

  @override
  void dispose() {
    t?.cancel();
    if (pending >= 60) db.addSession(null, startedAt ?? DateTime.now(), pending); // keep time studied even if the screen is left
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mm = (remaining ~/ 60).toString().padLeft(2, '0'), ss = (remaining % 60).toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(title: const Text('Study timer'), backgroundColor: C.navy, foregroundColor: Colors.white),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(focus ? 'Focus' : 'Break', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: C.teal)),
          const SizedBox(height: 16),
          SizedBox(
            width: 220, height: 220,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(child: CircularProgressIndicator(value: 1 - remaining / total, strokeWidth: 10, color: C.gold, backgroundColor: C.lightGold)),
              Text('$mm:$ss', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w800)),
            ]),
          ),
          const SizedBox(height: 24),
          Row(mainAxisSize: MainAxisSize.min, children: [
            FilledButton(style: FilledButton.styleFrom(backgroundColor: C.navy), onPressed: running ? _pause : _start, child: Text(running ? 'Pause' : 'Start')),
            const SizedBox(width: 12),
            OutlinedButton(onPressed: _reset, child: const Text('Reset & save')),
          ]),
          if (!running && focus && pending == 0)
            Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(onPressed: focusMin > 5 ? () => setState(() { focusMin -= 5; remaining = focusMin * 60; }) : null, icon: const Icon(Icons.remove)),
              Text('$focusMin min focus'),
              IconButton(onPressed: () => setState(() { focusMin += 5; remaining = focusMin * 60; }), icon: const Icon(Icons.add)),
            ]),
        ]),
      ),
    );
  }
}
