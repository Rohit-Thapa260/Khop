import 'package:flutter/material.dart';

import 'colors.dart';
import 'typography.dart';

ThemeData buildKhopTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: KColors.green700,
    primary: KColors.green700,
    onPrimary: KColors.surface,
    secondary: KColors.saffron,
    onSecondary: KColors.saffronInk,
    error: KColors.redInk,
    surface: KColors.surface,
    onSurface: KColors.ink,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Mukta',
    scaffoldBackgroundColor: KColors.ground,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    textTheme: TextTheme(
      displayLarge: KText.displayXL,
      headlineLarge: KText.h1,
      headlineMedium: KText.h2,
      headlineSmall: KText.h3,
      titleLarge: KText.h4,
      titleMedium: KText.bodyMediumBold,
      bodyLarge: KText.bodyLarge,
      bodyMedium: KText.bodyMedium,
      bodySmall: KText.caption,
      labelLarge: KText.buttonMedium,
      labelMedium: KText.labelMedium,
      labelSmall: KText.tag,
    ),
    dividerColor: KColors.border,
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: KColors.ink,
      contentTextStyle: KText.labelMedium.copyWith(color: KColors.surface),
      actionTextColor: KColors.saffron,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: KColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: KText.bodyMedium.copyWith(color: KColors.neutral400),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KColors.borderSoft),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KColors.borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KColors.green700, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KColors.redInk),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KColors.redInk, width: 2),
      ),
      errorStyle: KText.captionSmall.copyWith(color: KColors.redInk),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(KColors.surface),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? KColors.green700 : KColors.borderStrong,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? KColors.green700 : KColors.surface,
      ),
      side: const BorderSide(color: KColors.borderStrong, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? KColors.green700 : KColors.borderStrong,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: KColors.green700),
  );
}
