import 'package:flutter/material.dart';

class C {
  static const navy = Color(0xFF062B3D);
  static const teal = Color(0xFF075B64);
  static const gold = Color(0xFFD6A51D);
  static const lightGold = Color(0xFFFFF0C9);
  static const cream = Color(0xFFFFFDF7);
}

class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: C.cream,
        colorScheme: ColorScheme.fromSeed(seedColor: C.teal, primary: C.teal, secondary: C.gold),
      );
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: C.navy,
        colorScheme: ColorScheme.fromSeed(seedColor: C.teal, brightness: Brightness.dark, secondary: C.gold),
      );
}
