import 'package:flutter/material.dart';


class BarberColors {
  static const ink = Color(0xFF18211C);
  static const muted = Color(0xFF69736D);
  static const line = Color(0xFFE5E9E6);
  static const paper = Color(0xFFFCFDFB);
  static const soft = Color(0xFFF1F4F1);
  static const green = Color(0xFF235F46);
  static const greenDark = Color(0xFF174532);
  static const mint = Color(0xFFDBECE3);
  static const amber = Color(0xFF9B641F);
  static const red = Color(0xFFA33A35);
  static const star = Color(0xFFC48627);
  static const cream = Color(0xFFF3EFE4);
}


// Same font as the customer screens (bundled in assets/fonts).
const barberFont = 'Inter';

TextStyle barberText(double size, {FontWeight weight = FontWeight.w400, Color color = BarberColors.ink, double? spacing, double? height}) =>
    TextStyle(fontFamily: barberFont, fontSize: size, fontWeight: weight, color: color, letterSpacing: spacing, height: height);

const barberLogoAsset = 'assets/images/logo.png';
