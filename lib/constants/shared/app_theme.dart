import 'package:flutter/material.dart';

import 'app_palette.dart';

// US107: Shared light and dark application themes.
class AppTheme {
  static final light = buildTheme(AppPalette.light);
  static final dark = buildTheme(AppPalette.dark);

  static ThemeData buildTheme(AppPalette palette) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.light.primary,
      brightness: palette.isDark
          ? Brightness.dark
          : Brightness.light,
    );

    // Keep the original light theme and customise dark mode.
    final colors = palette.isDark
        ? scheme.copyWith(
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      primaryContainer: palette.avatar,
      onPrimaryContainer: palette.primary,
      surface: palette.surface,
      onSurface: palette.text,
      onSurfaceVariant: palette.secondary,
      outline: palette.border,
      outlineVariant: palette.border,
      error: palette.danger,
      errorContainer: palette.dangerLight,
      onError: const Color(0xFF3A0B0A),
      onErrorContainer: palette.danger,
    )
        : scheme;

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: colors,
      scaffoldBackgroundColor: palette.background,

      appBarTheme: AppBarThemeData(
        backgroundColor: palette.background,
        foregroundColor: palette.text,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),

      dividerTheme: DividerThemeData(
        color: palette.border,
      ),
    );
  }
}