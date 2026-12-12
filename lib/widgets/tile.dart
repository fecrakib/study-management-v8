import 'package:flutter/material.dart';
import '../core/theme.dart';

class PastelTile extends StatelessWidget {
  final String title;
  final String? sub;
  final IconData icon;
  final Color bg, fg;
  final VoidCallback? onTap;
  const PastelTile({super.key, required this.title, this.sub, required this.icon, required this.bg, required this.fg, this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(color: Color(0x1A062B3D), blurRadius: 10, offset: Offset(0, 4))]),
          child: Row(children: [
            Icon(icon, color: fg, size: 34),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: C.navy, fontSize: 15)),
              if (sub != null) Text(sub!, style: const TextStyle(color: C.navy, fontSize: 12)),
            ])),
            const Icon(Icons.chevron_right, color: C.navy),
          ]),
        ),
      );
}
