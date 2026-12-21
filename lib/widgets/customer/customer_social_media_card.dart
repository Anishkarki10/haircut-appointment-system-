// Reusable button for social sign-in.
import 'package:flutter/material.dart';
import '../../constants/customer/customer_app_images.dart';
import '../../constants/customer/customer_app_colors.dart';

class SocialMediaCard extends StatelessWidget {
  const SocialMediaCard({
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
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          foregroundColor: AppColors.text,
          backgroundColor: AppColors.surface,
          side: const BorderSide(
            color: AppColors.border,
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