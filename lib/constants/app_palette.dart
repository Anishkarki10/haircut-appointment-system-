import 'package:flutter/material.dart';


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
      isDark ? const Color(0xFF9BD5B5) : const Color(0xFF235F46);

  Color get onPrimary =>
      isDark ? const Color(0xFF102D1E) : Colors.white;

  Color get background =>
      isDark ? const Color(0xFF111B17) : const Color(0xFFFCFDFB);

  Color get authBackground =>
      isDark ? const Color(0xFF111B17) : const Color(0xFFFCFDFB);

  Color get surface =>
      isDark ? const Color(0xFF1C2922) : Colors.white;

  Color get text =>
      isDark ? const Color(0xFFF0F5F1) : const Color(0xFF18211C);

  Color get secondary =>
      isDark ? const Color(0xFFADBAB1) : const Color(0xFF69736D);

  Color get border =>
      isDark ? const Color(0xFF36483E) : const Color(0xFFE9EDEA);

  Color get avatar =>
      isDark ? const Color(0xFF284536) : const Color(0xFFDBECE3);

  Color get muted =>
      isDark ? const Color(0xFF1E2C25) : const Color(0xFFF1F3F0);

  Color get selected =>
      isDark ? const Color(0xFF263B30) : const Color(0xFFF1F6F3);

  Color get disabled =>
      isDark ? const Color(0xFF52645B) : const Color(0xFF9BB5A9);

  Color get banner =>
      isDark ? const Color(0xFF392E27) : const Color(0xFFF4EEE8);

  Color get danger =>
      isDark ? const Color(0xFFFF8A85) : const Color(0xFFD9534F);

  Color get dangerLight =>
      isDark ? const Color(0xFF442626) : const Color(0xFFFDECEC);

  Color get star =>
      isDark ? const Color(0xFFFFC766) : const Color(0xFFF5A623);
}