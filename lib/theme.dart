import 'package:flutter/material.dart';

const green = Color(0xFF0F4D3A);
const gold = Color(0xFFD4AF37);

ThemeData appTheme(Brightness b) {
  final dark = b == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    fontFamily: 'Amiri',
    colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: b)
        .copyWith(secondary: dark ? gold : green),
    scaffoldBackgroundColor:
        dark ? const Color(0xFF0B1A15) : const Color(0xFFFBF7EC),
    cardTheme: CardThemeData(
      color: dark ? const Color(0xFF14291F) : const Color(0xFFEFF5F1),
      elevation: 2,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: green,
      foregroundColor: Colors.white,
    ),
  );
}
