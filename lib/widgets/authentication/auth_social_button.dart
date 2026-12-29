import 'package:flutter/material.dart';

import '../../constants/shared/app_images.dart';
import '../../constants/shared/app_palette.dart';

// Reusable social sign-in button for both themes.
class AuthSocialButton extends StatelessWidget {
  const AuthSocialButton({
    super.key,
    this.image,
    required this.label,
    this.onTap,
  });

  final String? image;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);

    return SizedBox(
      width: double.infinity,

      child: OutlinedButton(
        onPressed: onTap,

        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 56),

          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),

          foregroundColor: colors.text,
          backgroundColor: colors.surface,

          side: BorderSide(
            color: colors.border,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),

        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Image.asset(
              image ?? AppImages.logo,
              height: 24,
              width: 24,
            ),

            const SizedBox(width: 10),

            Flexible(
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}