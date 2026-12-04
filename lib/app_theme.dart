import 'package:flutter/material.dart';

/// Cores do jogo, tiradas de uma carta náutica à noite.
abstract final class Sea {
  static const night = Color(0xFF07192B);
  static const panel = Color(0xFF0F2A43);
  static const water = Color(0xFF15405F);
  static const deep = Color(0xFF0E3350);
  static const grid = Color(0xFF2B5F82);
  static const foam = Color(0xFFDCEBF2);
  static const steel = Color(0xFF8FA6B5);
  static const hull = Color(0xFF6F8796);
  static const hullDark = Color(0xFF3E5462);
  static const deck = Color(0xFFA9BCC7);
  static const buoy = Color(0xFFFFB627);
  static const fire = Color(0xFFFF6B4A);
  static const wreck = Color(0xFF8E2B22);
}

/// Fontes do jogo: estêncil militar nos títulos, painel de comando no resto.
abstract final class GameFont {
  static const display = 'BlackOpsOne';
  static const body = 'ChakraPetch';

  /// Título em estêncil, com espaçamento de letreiro.
  static TextStyle title(double size, {Color color = Sea.foam}) => TextStyle(
    fontFamily: display,
    fontSize: size,
    letterSpacing: size * 0.06,
    color: color,
    height: 1.1,
  );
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
  const buttonText = TextStyle(
    fontFamily: GameFont.body,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.2,
  );
  const buttonShape = BeveledRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(10)),
  );

  final base = ThemeData(brightness: Brightness.dark).textTheme.apply(
    fontFamily: GameFont.body,
    bodyColor: Sea.foam,
    displayColor: Sea.foam,
  );
  TextStyle? stencil(TextStyle? style) => style?.copyWith(
    fontFamily: GameFont.display,
    fontWeight: FontWeight.normal,
    letterSpacing: 1,
  );
  final textTheme = base.copyWith(
    displayLarge: stencil(base.displayLarge),
    displayMedium: stencil(base.displayMedium),
    displaySmall: stencil(base.displaySmall),
    headlineLarge: stencil(base.headlineLarge),
    headlineMedium: stencil(base.headlineMedium),
    headlineSmall: stencil(base.headlineSmall),
    titleLarge: stencil(base.titleLarge),
    titleMedium: base.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 1,
    ),
  );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: GameFont.body,
    textTheme: textTheme,
    scaffoldBackgroundColor: Sea.night,
    appBarTheme: AppBarTheme(
      backgroundColor: Sea.night,
      titleTextStyle: GameFont.title(20),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        textStyle: buttonText,
        shape: buttonShape,
        side: const BorderSide(color: Sea.grid, width: 1.5),
      ),
    ),
    chipTheme: const ChipThemeData(
      labelStyle: TextStyle(
        fontFamily: GameFont.body,
        fontWeight: FontWeight.w600,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Sea.panel,
      border: OutlineInputBorder(),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Sea.panel,
      titleTextStyle: GameFont.title(22),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Sea.foam,
      contentTextStyle: TextStyle(
        fontFamily: GameFont.body,
        fontWeight: FontWeight.w600,
        color: Sea.night,
      ),
    ),
  );
}
