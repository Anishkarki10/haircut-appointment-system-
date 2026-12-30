// Used by Customer · Discover.
// Styles the service picker opened from All services.
// Colours shared by the Discover sections and price cards.
import 'package:flutter/material.dart';

import 'app_colors.dart';

// Colours used only on Discover.
class CustomerDiscoverStyle {
  static Color get background => AppColors.background;

  // Use the same set of backgrounds for the Explore by Price tiles.
  static const priceColors = [
    Color(0xFF165942), Color(0xFFE0F3EF),
    Color(0xFFEDF3DE), Color(0xFFE2EEE7),
  ];

  // Keep the service selection sheet colours together.
  static List<Color> get sheetColors => AppColors.dark
      ? [AppColors.surface, AppColors.selected]
      : const [Color(0xF5FFFFFF), Color(0xEDE6F5EE)];
  static const searchShadow = Color(0x15235F46);
}