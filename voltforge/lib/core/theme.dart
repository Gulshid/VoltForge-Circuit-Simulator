import 'package:flutter/material.dart';
ThemeData forgeTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF00796B), brightness: brightness);
  final background = dark ? const Color(0xFF111817) : const Color(0xFFF8FAF9);
  return ThemeData(useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(centerTitle: false, backgroundColor: background, surfaceTintColor: Colors.transparent, elevation: 0),
    navigationBarTheme: NavigationBarThemeData(height: 68, backgroundColor: scheme.surface, indicatorColor: scheme.secondaryContainer),
    cardTheme: CardThemeData(color: scheme.surface, elevation: 0, margin: const EdgeInsets.only(bottom: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: scheme.outlineVariant))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(48, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
    inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
  );
}
