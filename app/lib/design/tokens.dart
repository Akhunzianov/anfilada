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
  static const Radius card = Radius.circular(20);
  static const BorderRadius all = BorderRadius.all(card);
  static const BorderRadius button = BorderRadius.all(Radius.circular(14));
}

abstract final class AppColors {
  /// Winter Palace green and gold, which is the one visual cue every Petersburg
  /// resident recognises instantly.
  static const Color palaceGreen = Color(0xFF2E6B52);
  static const Color palaceGreenDark = Color(0xFF173F2F);
  static const Color palaceGold = Color(0xFFC9A227);
  static const Color goldLight = Color(0xFFF3E6B8);
  static const Color ink = Color(0xFF1D1B16);
  static const Color surface = Color(0xFFFAF6EE);
  static const Color card = Color(0xFFFFFFFF);
  static const Color muted = Color(0xFF6E6658);
  static const Color border = Color(0xFFEADFC9);
  static const Color surfaceDeep = Color(0xFFF2EAD9);
  static const Color danger = Color(0xFFB3261E);
  static const Color visited = palaceGreen;

  /// Bright answer buttons for kids' quests, one per option.
  static const List<Color> questOptions = [
    Color(0xFF3B82C4),
    Color(0xFFE0703A),
    Color(0xFF7A55B5),
    Color(0xFF2E8B72),
  ];
  static const Color success = Color(0xFF2E9E5B);

  /// Accents for telling game modes apart, muted to sit beside green and gold the
  /// way the palace's lapis, terracotta and amethyst rooms do.
  static const Color lapis = Color(0xFF345A8C);
  static const Color terracotta = Color(0xFFB4532F);
  static const Color amethyst = Color(0xFF6D4C7D);

  /// Soft shadow for raised cards: warm rather than grey, to sit on ivory.
  static const Color shadow = Color(0x165A4A1E);
}

abstract final class AppGradients {
  /// Headers and hero banners: the palace façade, dusk to day.
  static const LinearGradient palace = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.palaceGreenDark, AppColors.palaceGreen],
  );

  static const LinearGradient gilded = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.goldLight, AppColors.palaceGold],
  );
}

abstract final class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(color: AppColors.shadow, blurRadius: 14, offset: Offset(0, 4)),
  ];
}

abstract final class AppFonts {
  /// Display serif for titles, bundled in assets/fonts (SIL Open Font License). It is
  /// a variable font, so weight is set through a font variation.
  static const String display = 'PlayfairDisplay';

  /// Body text, bundled as static weights (SIL Open Font License) so that
  /// FontWeight works everywhere without font variations.
  static const String body = 'Manrope';

  static TextStyle displayStyle(double weight) => TextStyle(
        fontFamily: display,
        fontVariations: [FontVariation('wght', weight)],
      );
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.palaceGreen,
    primary: AppColors.palaceGreen,
    secondary: AppColors.palaceGold,
    surface: AppColors.surface,
  );
  final base = ThemeData(
      useMaterial3: true, colorScheme: scheme, fontFamily: AppFonts.body);
  final text = base.textTheme;

  TextStyle? display(TextStyle? style, double weight) => style
      ?.merge(AppFonts.displayStyle(weight))
      .copyWith(color: AppColors.ink);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.surface,
    textTheme: text.copyWith(
      displaySmall: display(text.displaySmall, 700),
      headlineMedium: display(text.headlineMedium, 700),
      headlineSmall: display(text.headlineSmall, 700),
      titleLarge: display(text.titleLarge, 700),
      titleMedium: display(text.titleMedium, 600),
      bodyLarge: text.bodyLarge?.copyWith(color: AppColors.ink, height: 1.4),
      bodyMedium: text.bodyMedium?.copyWith(color: AppColors.ink, height: 1.4),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.ink,
      // Sizes are only filled into the theme's text styles when it is applied, so a
      // style derived from them here would have none: give the size explicitly.
      titleTextStyle: AppFonts.displayStyle(700)
          .copyWith(fontSize: 22, color: AppColors.ink),
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.all,
        side: BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      border: OutlineInputBorder(
        borderRadius: AppRadius.button,
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.button,
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.button,
        borderSide: BorderSide(color: AppColors.palaceGold, width: 1.5),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.palaceGreen,
        foregroundColor: AppColors.card,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md - 2),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.button),
        textStyle: const TextStyle(
            fontFamily: AppFonts.body, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.palaceGreen,
        side: const BorderSide(color: AppColors.palaceGold, width: 1.5),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md - 2),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.button),
        textStyle: const TextStyle(
            fontFamily: AppFonts.body, fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.palaceGreenDark,
      contentTextStyle: TextStyle(color: AppColors.card),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.button),
      insetPadding: EdgeInsets.all(AppSpacing.md),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: AppColors.goldLight,
      surfaceTintColor: AppColors.card,
      shadowColor: AppColors.shadow,
      elevation: 3,
      labelTextStyle: WidgetStatePropertyAll(
        text.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.palaceGold,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.palaceGold,
      thumbColor: AppColors.palaceGreen,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.goldLight,
        side: const BorderSide(color: AppColors.palaceGold),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: AppRadius.card),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.all),
    ),
  );
}
