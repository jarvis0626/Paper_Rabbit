import 'package:flutter/material.dart';

/// Design tokens: one blue accent, parchment/white canvases, near-black
/// tiles, pill-shaped actions and hairline cards with no shadows.
abstract final class AppColors {
  static const primary = Color(0xFF0066CC);
  static const primaryFocus = Color(0xFF0071E3);
  static const primaryOnDark = Color(0xFF2997FF);
  static const canvas = Color(0xFFFFFFFF);
  static const parchment = Color(0xFFF5F5F7);
  static const pearl = Color(0xFFFAFAFC);
  static const tile1 = Color(0xFF272729);
  static const tile2 = Color(0xFF2A2A2C);
  static const tile3 = Color(0xFF252527);
  static const black = Color(0xFF000000);
  static const ink = Color(0xFF1D1D1F);
  static const inkMuted80 = Color(0xFF333333);
  static const inkMuted48 = Color(0xFF7A7A7A);
  static const bodyMutedOnDark = Color(0xFFCCCCCC);
  static const hairline = Color(0xFFE0E0E0);
}

abstract final class AppRadius {
  static const sm = 8.0;
  static const md = 11.0;
  static const lg = 18.0;
}

ThemeData buildLightTheme() => _build(Brightness.light);

ThemeData buildDarkTheme() => _build(Brightness.dark);

ThemeData _build(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final accent = dark ? AppColors.primaryOnDark : AppColors.primary;
  final ink = dark ? Colors.white : AppColors.ink;
  final muted = dark ? AppColors.bodyMutedOnDark : AppColors.inkMuted48;
  final canvas = dark ? AppColors.black : AppColors.parchment;
  final surface = dark ? AppColors.tile1 : AppColors.canvas;
  final hairline = dark ? const Color(0xFF3A3A3C) : AppColors.hairline;
  final accentTint = dark ? const Color(0xFF0A2A4A) : const Color(0xFFE5F0FB);

  final scheme = ColorScheme(
    brightness: brightness,
    primary: accent,
    onPrimary: Colors.white,
    primaryContainer: accentTint,
    onPrimaryContainer: ink,
    secondary: accent,
    onSecondary: Colors.white,
    secondaryContainer: dark ? AppColors.tile2 : AppColors.parchment,
    onSecondaryContainer: ink,
    tertiary: accent,
    onTertiary: Colors.white,
    tertiaryContainer: dark ? AppColors.tile3 : AppColors.pearl,
    onTertiaryContainer: ink,
    error: const Color(0xFFD70015),
    onError: Colors.white,
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceContainerLowest: dark ? AppColors.black : AppColors.canvas,
    surfaceContainerLow: dark ? AppColors.tile3 : AppColors.canvas,
    surfaceContainer: dark ? AppColors.tile1 : AppColors.parchment,
    surfaceContainerHigh: dark ? AppColors.tile2 : const Color(0xFFEDEDF0),
    surfaceContainerHighest: dark
        ? const Color(0xFF323234)
        : const Color(0xFFE8E8ED),
    outline: dark ? const Color(0xFF6E6E73) : const Color(0xFFB0B0B5),
    outlineVariant: hairline,
    inverseSurface: dark ? AppColors.parchment : AppColors.ink,
    onInverseSurface: dark ? AppColors.ink : Colors.white,
    inversePrimary: dark ? AppColors.primary : AppColors.primaryOnDark,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  // Tight tracking on display sizes, 17px body, weights 300/400/600 only.
  TextStyle t(double size, FontWeight weight, double height, double spacing) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: spacing,
        color: ink,
      );
  final text = TextTheme(
    displayLarge: t(56, FontWeight.w600, 1.07, -0.28),
    displayMedium: t(40, FontWeight.w600, 1.10, -0.2),
    displaySmall: t(34, FontWeight.w600, 1.15, -0.374),
    headlineLarge: t(28, FontWeight.w600, 1.14, -0.2),
    headlineMedium: t(28, FontWeight.w400, 1.18, 0.196),
    headlineSmall: t(21, FontWeight.w600, 1.19, 0.231),
    titleLarge: t(21, FontWeight.w600, 1.24, -0.2),
    titleMedium: t(17, FontWeight.w600, 1.29, -0.374),
    titleSmall: t(14, FontWeight.w600, 1.29, -0.224),
    bodyLarge: t(17, FontWeight.w400, 1.47, -0.374),
    bodyMedium: t(17, FontWeight.w400, 1.47, -0.374),
    bodySmall: t(14, FontWeight.w400, 1.43, -0.224),
    labelLarge: t(17, FontWeight.w400, 1.0, -0.374),
    labelMedium: t(14, FontWeight.w400, 1.29, -0.224),
    labelSmall: t(12, FontWeight.w400, 1.2, -0.12),
  );

  const pill = WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder());
  const buttonPadding = WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 22, vertical: 11),
  );
  // 44 x 44 minimum touch target everywhere.
  const minSize = WidgetStatePropertyAll(Size(44, 44));
  final buttonText = WidgetStatePropertyAll(
    TextStyle(fontSize: 17, fontWeight: FontWeight.w400, letterSpacing: -0.374),
  );
  Color pick(Set<WidgetState> s, Color on, Color off) =>
      s.contains(WidgetState.selected) ? on : off;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: canvas,
    textTheme: text,
    splashFactory: NoSplash.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: canvas.withValues(alpha: 0.94),
      surfaceTintColor: Colors.transparent,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.headlineSmall!.copyWith(letterSpacing: -0.2),
      shape: Border(bottom: BorderSide(color: hairline, width: 0.5)),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: hairline),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: pill,
        padding: buttonPadding,
        minimumSize: minSize,
        textStyle: buttonText,
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStateProperty.resolveWith(
          // Action Blue on both canvases keeps white labels readable.
          (s) =>
              s.contains(WidgetState.disabled) ? hairline : AppColors.primary,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? muted : Colors.white,
        ),
        overlayColor: const WidgetStatePropertyAll(Color(0x1A000000)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: pill,
        padding: buttonPadding,
        minimumSize: minSize,
        textStyle: buttonText,
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? muted : accent,
        ),
        side: WidgetStateProperty.resolveWith(
          (s) => BorderSide(
            color: s.contains(WidgetState.disabled) ? hairline : accent,
          ),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        shape: pill,
        minimumSize: minSize,
        textStyle: buttonText,
        foregroundColor: WidgetStatePropertyAll(accent),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: pill,
        minimumSize: minSize,
        textStyle: WidgetStatePropertyAll(text.labelMedium),
        side: WidgetStatePropertyAll(BorderSide(color: hairline)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => pick(s, ink, surface),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => pick(s, dark ? AppColors.ink : Colors.white, ink),
        ),
        iconColor: WidgetStateProperty.resolveWith(
          (s) => pick(s, dark ? AppColors.ink : Colors.white, ink),
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: hairline),
      backgroundColor: surface,
      selectedColor: accentTint,
      checkmarkColor: accent,
      labelStyle: text.labelMedium,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      hintStyle: text.bodyLarge!.copyWith(color: muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.primaryFocus, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: canvas.withValues(alpha: 0.96),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 64,
      indicatorColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => text.labelSmall!.copyWith(
          color: pick(s, accent, muted),
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: pick(s, accent, muted)),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: canvas,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? AppColors.parchment : AppColors.ink,
      contentTextStyle: text.bodySmall!.copyWith(
        color: dark ? AppColors.ink : Colors.white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    dividerTheme: DividerThemeData(color: hairline, thickness: 0.5, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
    expansionTileTheme: ExpansionTileThemeData(
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: accent,
      collapsedIconColor: muted,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: dark ? AppColors.parchment : AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      textStyle: text.labelSmall!.copyWith(
        color: dark ? AppColors.ink : Colors.white,
      ),
    ),
  );
}
