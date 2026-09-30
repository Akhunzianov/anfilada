import 'package:flutter/material.dart';

/// Design tokens. Features must never hardcode a colour, spacing or font size —
/// if something is missing here, slice 1 adds it.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

abstract final class AppRadius {
  static const Radius card = Radius.circular(16);
  static const BorderRadius all = BorderRadius.all(card);
}

abstract final class AppColors {
  /// Winter Palace green and gold, which is the one visual cue every Petersburg
  /// resident recognises instantly.
  static const Color palaceGreen = Color(0xFF2E6B52);
  static const Color palaceGold = Color(0xFFC9A227);
  static const Color ink = Color(0xFF1A1A1A);
  static const Color surface = Color(0xFFFAF8F3);
  static const Color muted = Color(0xFF6B6B6B);
  static const Color danger = Color(0xFFB3261E);
  static const Color visited = palaceGreen;
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.palaceGreen,
    primary: AppColors.palaceGreen,
    secondary: AppColors.palaceGold,
    surface: AppColors.surface,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.surface,
    appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0),
    cardTheme: const CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.all),
    ),
  );
}
