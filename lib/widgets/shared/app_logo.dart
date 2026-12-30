import 'package:flutter/material.dart';

import '../../constants/app_images.dart';
import '../../constants/app_palette.dart';

// Reuse the KapalTime logo in both light and dark mode.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 44,
    this.showText = true,
  });

  final double size;
  final bool showText;

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            AppImages.logo,
            height: size,
            width: size,
          ),
        ),

        // Allow screens to hide the app name.
        if (showText) ...[
          const SizedBox(width: 12),
          Text(
            'KapalTime',
            style: TextStyle(
              color: colors.primary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
        ],
      ],
    );
  }
}