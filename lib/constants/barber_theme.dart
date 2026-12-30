// Used by Barber · Today and Profile.
// Supplies the barber workspace colours and text styles.
import 'package:flutter/material.dart';

import 'app_colors.dart';


class BarberColors {
  // Shared with the customer screens so both sides look the same.
  static const ink = AppColors.text;
  static const muted = AppColors.secondary;
  static const line = AppColors.border;
  static const paper = AppColors.background;
  static const soft = AppColors.muted;
  static const green = AppColors.primary;
  static const greenDark = Color(0xFF174532);
  static const mint = AppColors.avatar;
  static const amber = Color(0xFF9B641F);
  static const red = Color(0xFFA33A35);
  static const star = AppColors.star;
  static const cream = Color(0xFFF3EFE4);
}


// Same font as the customer screens (bundled in assets/fonts).
const barberFont = 'Inter';

TextStyle barberText(double size, {FontWeight weight = FontWeight.w400, Color color = BarberColors.ink, double? spacing, double? height}) =>
    TextStyle(fontFamily: barberFont, fontSize: size, fontWeight: weight, color: color, letterSpacing: spacing, height: height);

const barberLogoAsset = 'assets/images/logo.png';

// Soft green fade at the top of a page, the same as the customer pages.
const barberPageBackground = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.selected, AppColors.background, AppColors.background],
    stops: [0, 0.48, 1],
  ),
);
