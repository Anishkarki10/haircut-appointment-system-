// US107: keeps the salon colours (BarberColors) in step with the app theme.
// The salon screens read their colours from BarberColors rather than from the
// theme, so when the theme changes every screen below is redrawn once.
import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';

class BarberThemeScope extends StatelessWidget {
  const BarberThemeScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark != BarberColors.dark) {
      BarberColors.dark = dark;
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
