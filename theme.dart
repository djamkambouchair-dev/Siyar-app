import 'package:flutter/material.dart';

const ink = Color(0xFF14263D);
const rubric = Color(0xFFA4222F);
const gold = Color(0xFFA8842C);

ThemeData appTheme(Brightness b) {
  final dark = b == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    fontFamily: 'Amiri',
    colorScheme: ColorScheme.fromSeed(seedColor: ink, brightness: b)
        .copyWith(secondary: dark ? const Color(0xFFEE8089) : rubric),
    scaffoldBackgroundColor:
        dark ? const Color(0xFF111D2C) : const Color(0xFFF8FAFB),
    appBarTheme: const AppBarTheme(
      backgroundColor: ink,
      foregroundColor: Color(0xFFF4EFE0),
      centerTitle: true,
      shape: Border(bottom: BorderSide(color: gold, width: 3)),
    ),
  );
}
