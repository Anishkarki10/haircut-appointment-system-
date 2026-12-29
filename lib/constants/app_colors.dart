// Used by Customer, barber and admin · Login and shared controls.
// Provides colours for text, actions, feedback and backgrounds.
// Shared colours for the customer screens and widgets.
// Common colours used in screens, buttons, cards and messages.
import 'package:flutter/material.dart';

class AppColors {
  // Main brand colour used for selected controls and primary buttons.
  static const primary = Color(0xFF235F46);
  static const background = Color(0xFFFCFDFB);
  static const authBackground = Color(0xFFFCFDFB);

  // Text colours and borders shared by the forms and cards.
  static const text = Color(0xFF18211C);
  static const secondary = Color(0xFF69736D);
  static const border = Color(0xFFE9EDEA);
  static const avatar = Color(0xFFDBECE3);

  static const surface = Colors.white;
  static const muted = Color(0xFFF1F3F0);
  static const selected = Color(0xFFF1F6F3);
  static const disabled = Color(0xFF9BB5A9);

  static const banner = Color(0xFFF4EEE8);
  // Colours used for destructive actions and error messages.
  static const danger = Color(0xFFD9534F);
  static const dangerLight = Color(0xFFFDECEC);
  static const star = Color(0xFFF5A623);
}
