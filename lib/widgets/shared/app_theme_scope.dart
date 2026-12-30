// US107: keeps AppColors (customer) and BarberColors (salon) in step with the
// app theme. Screens read those colours directly rather than from the theme,
// so when the theme changes every screen below is redrawn once.
import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';

class AppThemeScope extends StatelessWidget {
  const AppThemeScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark != AppColors.dark) {
      AppColors.dark = dark;
      // Mark every screen below for a redraw with the new colours.
      void redraw(Element element) {
        element.markNeedsBuild();
        element.visitChildren(redraw);
      }
      (context as Element).visitChildren(redraw);
    }
    return child;
  }
}
