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
}
