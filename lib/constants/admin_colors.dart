// Used by Admin · Home, Bookings and Overview.
// Keeps admin colours consistent across pages and status labels.
import 'package:flutter/material.dart';

import 'app_colors.dart';

// US107: follows the same light or dark switch as the customer and salon
// colours, which AppThemeScope keeps in step with the app theme.
class AdminColors {
  static Color get background => AppColors.dark ? const Color(0xFF111B17) : const Color(0xFFFCFDFB);
  static Color get surface => AppColors.dark ? const Color(0xFF1C2922) : Colors.white;
  static Color get primary => AppColors.dark ? const Color(0xFFA9BFE8) : const Color(0xFF405B8B);
  static Color get darkBlue => AppColors.dark ? const Color(0xFF33466B) : const Color(0xFF253450);
  static Color get green => AppColors.dark ? const Color(0xFF9BD5B5) : const Color(0xFF195746);

  static Color get text => AppColors.dark ? const Color(0xFFF0F5F1) : const Color(0xFF17211E);
  static Color get secondary => AppColors.dark ? const Color(0xFFADBAB1) : const Color(0xFF85918B);
  static Color get border => AppColors.dark ? const Color(0xFF36483E) : const Color(0xFFE8ECE9);

  static Color get chartBackground => AppColors.dark ? const Color(0xFF26352D) : const Color(0xFFF1F4F1);

  // Text and icons on a filled primary, danger or header chip.
  static Color get onPrimary => AppColors.dark ? const Color(0xFF14223C) : Colors.white;
  static Color get onDanger => AppColors.dark ? const Color(0xFF3A0B0A) : Colors.white;

  static Color get warning => AppColors.dark ? const Color(0xFFE5B26A) : const Color(0xFFA16A22);
  static Color get warningBackground => AppColors.dark ? const Color(0xFF3D3020) : const Color(0xFFF5E8CE);

  static Color get danger => AppColors.dark ? const Color(0xFFFF8A85) : const Color(0xFFB34444);
  static Color get dangerBackground => AppColors.dark ? const Color(0xFF442626) : const Color(0xFFF5DDDD);
}