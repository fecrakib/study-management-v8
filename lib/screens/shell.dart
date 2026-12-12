import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'home_screen.dart';
import 'topics_screen.dart';
import 'library_screen.dart';
import 'analytics_screen.dart';
import 'profile_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  static const names = ['Home', 'Topics', 'Library', 'Analytics', 'Profile'];
  @override
  Widget build(BuildContext context) => Scaffold(
        body: i == 0 ? const HomeScreen() : i == 1 ? const TopicsScreen() : i == 2 ? const LibraryScreen() : i == 3 ? const AnalyticsScreen() : i == 4 ? const ProfileScreen() : Center(child: Text('${names[i]} – coming in next phase')),
        bottomNavigationBar: NavigationBar(
          backgroundColor: C.navy,
          indicatorColor: C.gold.withOpacity(.25),
          selectedIndex: i,
          onDestinationSelected: (v) => setState(() => i = v),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined, color: Colors.white70), selectedIcon: Icon(Icons.home, color: C.gold), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.layers_outlined, color: Colors.white70), selectedIcon: Icon(Icons.layers, color: C.gold), label: 'Topics'),
            NavigationDestination(icon: Icon(Icons.local_library_outlined, color: Colors.white70), selectedIcon: Icon(Icons.local_library, color: C.gold), label: 'Library'),
            NavigationDestination(icon: Icon(Icons.bar_chart, color: Colors.white70), selectedIcon: Icon(Icons.bar_chart, color: C.gold), label: 'Analytics'),
            NavigationDestination(icon: Icon(Icons.person_outline, color: Colors.white70), selectedIcon: Icon(Icons.person, color: C.gold), label: 'Profile'),
          ],
        ),
      );
}
