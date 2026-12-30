// Used by Customer, barber and admin · Login and shared controls.
// Provides colours for text, actions, feedback and backgrounds.
// Shared colours for the customer screens and widgets.
// Common colours used in screens, buttons, cards and messages.
import 'package:flutter/material.dart';

import 'app_palette.dart';

class AppColors {
  // US107: true while the app is in dark mode. AppThemeScope (set up in
  // main.dart) keeps it in step with the app theme and redraws the screens.
  static bool dark = false;

  static AppPalette get _palette => dark ? AppPalette.dark : AppPalette.light;

  // Main brand colour used for selected controls and primary buttons.
  static Color get primary => _palette.primary;
  static Color get background => _palette.background;
  static Color get authBackground => _palette.authBackground;

  // Text colours and borders shared by the forms and cards.
  static Color get text => _palette.text;
  static Color get secondary => _palette.secondary;
  static Color get border => _palette.border;
  static Color get avatar => _palette.avatar;

  static Color get surface => _palette.surface;
  static Color get muted => _palette.muted;
  static Color get selected => _palette.selected;
  static Color get disabled => _palette.disabled;

  static Color get banner => _palette.banner;
  // Colours used for destructive actions and error messages.
  static Color get danger => _palette.danger;
  static Color get dangerLight => _palette.dangerLight;
  static Color get star => _palette.star;

  // Text and icons on a green (primary) button or chip.
  static Color get onPrimary => _palette.onPrimary;
  // The deep green bar at the top of Discover. Stays dark so white text reads.
  static Color get brandBar => dark ? const Color(0xFF1A3D2E) : const Color(0xFF235F46);
  // Pale fade behind a chosen time or service.
  static List<Color> get selectedGradient =>
      dark ? const [Color(0xFF263B30), Color(0xFF284536)] : const [Color(0xFFF6FAF7), Color(0xFFDCEBE1)];
  // "Last place" warnings.
  static Color get warning => dark ? const Color(0xFFE5B26A) : const Color(0xFF9B641F);
  static Color get warningLight => dark ? const Color(0xFF3D3020) : const Color(0xFFFFF1DB);
  // Loading placeholders.
  static Color get shimmerBase => dark ? const Color(0xFF26352D) : const Color(0xFFE0E0E0);
  static Color get shimmerHighlight => dark ? const Color(0xFF344A3E) : const Color(0xFFF5F5F5);
}
