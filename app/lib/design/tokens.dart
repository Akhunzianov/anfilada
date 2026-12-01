import 'package:material_ui/material_ui.dart';

/// Design tokens. Features must never hardcode a colour, spacing or font size —
/// if something is missing here, slice 1 adds it.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  static double page(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 600 ? md : lg;
}

abstract final class AppRadius {
  static const Radius card = Radius.zero;
  static const BorderRadius all = BorderRadius.all(card);
  static const BorderRadius button = BorderRadius.all(Radius.zero);

  /// Shared square geometry for controls and chips.
  static const BorderRadius pill = BorderRadius.all(Radius.zero);
}

abstract final class AppColors {
  /// Winter Palace green and gold, which is the one visual cue every Petersburg
  /// resident recognises instantly.
  static const Color palaceGreen = Color(0xFF146653);
  static const Color palaceGreenDark = Color(0xFF103E34);
  static const Color palaceGold = Color(0xFFF3B75C);
  static const Color goldLight = Color(0xFFFFE8BD);
  static const Color ink = Color(0xFF172E29);
  static const Color surface = Color(0xFFF2F5F3);
  static const Color card = Color(0xFFFFFFFF);
  static const Color muted = Color(0xFF647971);
  static const Color border = Color(0xFFDCDDD2);
  static const Color surfaceDeep = Color(0xFFE8EFEA);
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

  static const Color lapisLight = Color(0xFF5B83B8);
  static const Color terracottaLight = Color(0xFFD9774F);
  static const Color amethystLight = Color(0xFF9473A6);
  static const Color palaceGreenLight = Color(0xFF4C8F70);

  /// Soft shadow for raised cards: warm rather than grey, to sit on ivory.
  static const Color shadow = Color(0x165A4A1E);
  static const Color shadowDeep = Color(0x2A3B2E12);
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

  /// A lighter shade of an accent into the accent itself, so filled tiles and badges
  /// look lit from the top-left rather than flat.
  static LinearGradient accent(Color color) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [lightOf(color), color],
      );

  static Color lightOf(Color color) => switch (color) {
        AppColors.lapis => AppColors.lapisLight,
        AppColors.terracotta => AppColors.terracottaLight,
        AppColors.amethyst => AppColors.amethystLight,
        AppColors.palaceGreen => AppColors.palaceGreenLight,
        AppColors.palaceGreenDark => AppColors.palaceGreen,
        _ => Color.lerp(color, AppColors.card, 0.25) ?? color,
      };
}

abstract final class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(color: AppColors.shadow, blurRadius: 0, offset: Offset(4, 4)),
    BoxShadow(color: AppColors.shadow, blurRadius: 0, offset: Offset(1, 1)),
  ];

  /// For what floats above the page: the hero banner and the navigation bar.
  static const List<BoxShadow> floating = [
    BoxShadow(color: AppColors.shadowDeep, blurRadius: 0, offset: Offset(4, 4)),
  ];
}

abstract final class AppFonts {
  /// Pixel headings and controls; Handjet includes Cyrillic and Latin glyphs.
  /// Its lowercase is about 0.6 of the size and heavy weights fill the gaps between
  /// pixels: keep small text at 20px or more, labels at 400, headings at 600.
  /// Its only zero carries a dot that reads as 8, so counts use [body].
  static const String display = 'Handjet';

  /// Body text, bundled as static weights (SIL Open Font License) so that
  /// FontWeight works everywhere without font variations.
  static const String body = 'Rubik';

  static TextStyle displayStyle(double weight) => const TextStyle(
        fontFamily: display,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
      );
}

ThemeData buildAppTheme({Brightness brightness = Brightness.light}) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: AppColors.palaceGreen,
    primary: dark ? const Color(0xFFBFE5C7) : AppColors.palaceGreen,
    secondary: AppColors.palaceGold,
    surface: dark ? const Color(0xFF182C2B) : AppColors.surface,
  );
  final surface = scheme.surface;
  final card = dark ? const Color(0xFF223A36) : AppColors.card;
  final ink = scheme.onSurface;
  final border = dark ? const Color(0xFF547268) : AppColors.border;
  final base = ThemeData(
      useMaterial3: true, colorScheme: scheme, fontFamily: AppFonts.body);
  final text = base.textTheme;

  TextStyle? display(TextStyle? style, double weight) =>
      style?.merge(AppFonts.displayStyle(weight)).copyWith(color: ink);

  TextStyle? heading(TextStyle? style, double letterSpacing) => style?.copyWith(
        fontFamily: AppFonts.display,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        height: 1.2,
        color: ink,
      );

  return base.copyWith(
    scaffoldBackgroundColor: surface,
    textTheme: text.copyWith(
      displaySmall:
          display(text.displaySmall, 700)?.copyWith(fontSize: 40, height: 1.1),
      headlineMedium:
          heading(text.headlineMedium, -1)?.copyWith(fontSize: 30, height: 1.1),
      headlineSmall: heading(text.headlineSmall, -0.6),
      titleLarge: heading(text.titleLarge, -0.4)?.copyWith(fontSize: 24),
      titleMedium: text.titleMedium?.copyWith(
          fontFamily: AppFonts.body,
          fontWeight: FontWeight.w600,
          height: 1.35,
          color: ink),
      bodyLarge:
          text.bodyLarge?.copyWith(color: ink, height: 1.5, fontSize: 16),
      bodyMedium:
          text.bodyMedium?.copyWith(color: ink, height: 1.45, fontSize: 15),
      labelLarge: text.labelLarge?.copyWith(
          fontFamily: AppFonts.display,
          fontSize: 22,
          fontWeight: FontWeight.w400),
      labelMedium: text.labelMedium?.copyWith(
          fontFamily: AppFonts.display,
          fontSize: 22,
          fontWeight: FontWeight.w400),
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: surface,
      foregroundColor: ink,
      // Sizes are only filled into the theme's text styles when it is applied, so a
      // style derived from them here would have none: give the size explicitly.
      titleTextStyle: TextStyle(
        fontFamily: AppFonts.display,
        fontWeight: FontWeight.w600,
        fontSize: 22,
        letterSpacing: -0.5,
        color: ink,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: card,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.all),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      border: OutlineInputBorder(
        borderRadius: AppRadius.button,
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.button,
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppRadius.button,
        borderSide: BorderSide(color: AppColors.palaceGold, width: 1.5),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48))),
    textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            textStyle:
                const TextStyle(fontFamily: AppFonts.body, fontSize: 16))),
    dividerTheme: DividerThemeData(color: border),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.button),
        textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 16,
            fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: scheme.primary,
        side: BorderSide(color: border, width: 2),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.button),
        textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 16,
            fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.palaceGreenDark,
      contentTextStyle: TextStyle(color: AppColors.card),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.pill),
      insetPadding: EdgeInsets.all(AppSpacing.md),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.palaceGreenDark,
      indicatorColor: AppColors.palaceGold,
      surfaceTintColor: AppColors.palaceGreenDark,
      elevation: 0,
      height: 70,
      indicatorShape:
          const RoundedRectangleBorder(borderRadius: AppRadius.button),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.palaceGreenDark
              : AppColors.goldLight.withValues(alpha: 0.75),
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => text.labelSmall?.copyWith(
          fontSize: 11,
          letterSpacing: 0,
          fontWeight: FontWeight.w700,
          color: states.contains(WidgetState.selected)
              ? AppColors.goldLight
              : AppColors.goldLight.withValues(alpha: 0.75),
        ),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.palaceGold,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.palaceGold,
      thumbColor: AppColors.palaceGreen,
    ),
    chipTheme: ChipThemeData(
        shape: const RoundedRectangleBorder(),
        side: BorderSide(color: border, width: 2)),
    popupMenuTheme: PopupMenuThemeData(
        shape:
            RoundedRectangleBorder(side: BorderSide(color: border, width: 2))),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: const RoundedRectangleBorder(),
        selectedBackgroundColor: AppColors.palaceGreen,
        selectedForegroundColor: card,
        side: BorderSide(color: border),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: AppRadius.card),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: card,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.all),
    ),
  );
}

ThemeData adaptAppTheme(ThemeData theme, double width) {
  if (width >= 600) return theme;
  final text = theme.textTheme;
  return theme.copyWith(
      textTheme: text.copyWith(
    displaySmall: text.displaySmall?.copyWith(fontSize: 32, height: 1.15),
    headlineMedium: text.headlineMedium?.copyWith(fontSize: 26, height: 1.15),
    headlineSmall: text.headlineSmall?.copyWith(fontSize: 24, height: 1.2),
  ));
}
