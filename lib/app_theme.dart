import 'package:flutter/material.dart';

/// Cores do jogo, tiradas de uma carta náutica à noite.
abstract final class Sea {
  static const night = Color(0xFF07192B);
  static const panel = Color(0xFF0F2A43);
  static const water = Color(0xFF15405F);
  static const grid = Color(0xFF2B5F82);
  static const foam = Color(0xFFDCEBF2);
  static const steel = Color(0xFF8FA6B5);
  static const buoy = Color(0xFFFFB627);
  static const fire = Color(0xFFFF6B4A);
  static const wreck = Color(0xFF8E2B22);
}

ThemeData buildTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Sea.buoy,
        brightness: Brightness.dark,
      ).copyWith(
        primary: Sea.buoy,
        onPrimary: Sea.night,
        surface: Sea.night,
        onSurface: Sea.foam,
        error: Sea.fire,
      );
  const buttonSize = Size.fromHeight(52);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Sea.night,
    appBarTheme: const AppBarTheme(backgroundColor: Sea.night),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: buttonSize),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Sea.panel,
      border: OutlineInputBorder(),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Sea.foam,
      contentTextStyle: TextStyle(color: Sea.night),
    ),
  );
}
