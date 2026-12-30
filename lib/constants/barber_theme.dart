// Used by Barber · Today and Profile.
// Supplies the barber workspace colours and text styles.
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_palette.dart';


class BarberColors {
  // US107: true while the app is in dark mode (the same switch as AppColors).
  static bool get dark => AppColors.dark;
  static set dark(bool value) => AppColors.dark = value;

  // Shared with the customer screens so both sides look the same.
  static AppPalette get _palette => dark ? AppPalette.dark : AppPalette.light;

  static Color get ink => _palette.text;
  static Color get muted => _palette.secondary;
  static Color get line => _palette.border;
  static Color get paper => _palette.background;
  static Color get soft => _palette.muted;
  static Color get green => _palette.primary;
  // Text and icons on a green background.
  static Color get onGreen => _palette.onPrimary;
  // Cards, sheets and fields: white in light mode.
  static Color get surface => _palette.surface;
  static Color get mint => _palette.avatar;
  static Color get star => _palette.star;
  static Color get greenDark => dark ? const Color(0xFFB9E3CB) : const Color(0xFF174532);
  static Color get amber => dark ? const Color(0xFFE5B26A) : const Color(0xFF9B641F);
  static Color get red => dark ? const Color(0xFFFF8A85) : const Color(0xFFA33A35);
  static Color get cream => dark ? const Color(0xFF342D21) : const Color(0xFFF3EFE4);
  // Text on a red background.
  static Color get onRed => dark ? const Color(0xFF3A0B0A) : Colors.white;
  // Pale tints behind red, green and amber details.
  static Color get redSoft => dark ? const Color(0xFF442626) : const Color(0xFFF9E5E3);
  static Color get greenSoft => dark ? const Color(0xFF203A2D) : const Color(0xFFF1F8F4);
  static Color get amberText => dark ? const Color(0xFFF0C989) : const Color(0xFF7C4D11);
  static Color get amberSoft => dark ? const Color(0xFF3D3020) : const Color(0xFFF5E5C6);
  static Color get redText => dark ? const Color(0xFFFFB3AF) : const Color(0xFF852F2B);
  static Color get redBadge => dark ? const Color(0xFF4A2A28) : const Color(0xFFF6D9D7);
  static Color get creamSoft => dark ? const Color(0xFF2B271E) : const Color(0xFFFFFAF0);
  static Color get creamLine => dark ? const Color(0xFF4A4030) : const Color(0xFFEAD9BC);
  // Dashed borders and switches that are off.
  static Color get outline => dark ? const Color(0xFF52645B) : const Color(0xFFCBD1CC);
}


// Same font as the customer screens (bundled in assets/fonts).
const barberFont = 'Inter';

TextStyle barberText(double size, {FontWeight weight = FontWeight.w400, Color? color, double? spacing, double? height}) =>
    TextStyle(fontFamily: barberFont, fontSize: size, fontWeight: weight, color: color ?? BarberColors.ink, letterSpacing: spacing, height: height);

const barberLogoAsset = 'assets/images/logo.png';

// Soft green fade at the top of a page, the same as the customer pages.
BoxDecoration get barberPageBackground {
  final palette = BarberColors.dark ? AppPalette.dark : AppPalette.light;
  return BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [palette.selected, palette.background, palette.background],
      stops: const [0, 0.48, 1],
    ),
  );
}
