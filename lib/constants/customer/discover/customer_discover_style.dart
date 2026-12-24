import 'package:flutter/material.dart';

import '../../shared/app_colors.dart';

// Colours used only on Discover.
class CustomerDiscoverStyle {
  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.selected, AppColors.background, AppColors.background],
    stops: [0, 0.48, 1],
  );

  static const priceColors = [
    Color(0xFF165942), Color(0xFFE0F3EF),
    Color(0xFFEDF3DE), Color(0xFFE2EEE7),
  ];

  static const sheetColors = [Color(0xF5FFFFFF), Color(0xEDE6F5EE)];
  static const searchShadow = Color(0x15235F46);
}