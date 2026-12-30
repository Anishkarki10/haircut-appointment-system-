import 'package:flutter/material.dart';

import 'app_colors.dart';

// US107: Colours that change with the selected app theme.
class AppPalette {
  final bool isDark;

  const AppPalette({required this.isDark});

  static const light = AppPalette(isDark: false);
  static const dark = AppPalette(isDark: true);

  // Read the current theme from the widget context.
  static AppPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? dark
        : light;
  }

  Color get primary =>
      isDark ? const Color(0xFF9BD5B5) : AppColors.primary;

  Color get onPrimary =>
      isDark ? const Color(0xFF102D1E) : Colors.white;

  Color get background =>
      isDark ? const Color(0xFF111B17) : AppColors.background;

  Color get authBackground =>
      isDark ? const Color(0xFF111B17) : AppColors.authBackground;

  Color get surface =>
      isDark ? const Color(0xFF1C2922) : AppColors.surface;

  Color get text =>
      isDark ? const Color(0xFFF0F5F1) : AppColors.text;

  Color get secondary =>
      isDark ? const Color(0xFFADBAB1) : AppColors.secondary;

  Color get border =>
      isDark ? const Color(0xFF36483E) : AppColors.border;

  Color get avatar =>
      isDark ? const Color(0xFF284536) : AppColors.avatar;

  Color get muted =>
      isDark ? const Color(0xFF1E2C25) : AppColors.muted;

  Color get selected =>
      isDark ? const Color(0xFF263B30) : AppColors.selected;

  Color get disabled =>
      isDark ? const Color(0xFF52645B) : AppColors.disabled;

  Color get banner =>
      isDark ? const Color(0xFF392E27) : AppColors.banner;

  Color get danger =>
      isDark ? const Color(0xFFFF8A85) : AppColors.danger;

  Color get dangerLight =>
      isDark ? const Color(0xFF442626) : AppColors.dangerLight;

  Color get star =>
      isDark ? const Color(0xFFFFC766) : AppColors.star;
}