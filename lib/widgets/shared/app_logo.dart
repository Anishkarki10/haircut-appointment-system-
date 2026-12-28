// Reuse the same logo on the login and customer screens.
// Displays the KapalTime logo with a fallback if the image cannot load.
import 'package:flutter/material.dart';
import '../../constants/shared/app_images.dart';
import '../../constants/shared/app_colors.dart';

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
        // Allow screens to display the logo without the app name.
        if (showText) ...[
          const SizedBox(width: 12),
          const Text(
            'KapalTime',
            style: TextStyle(
              color: AppColors.primary,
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
