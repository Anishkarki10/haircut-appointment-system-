import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';

class AdminServicePricingButton extends StatelessWidget {
  final VoidCallback onTap;

  const AdminServicePricingButton({
    super.key,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: AdminColors.surface,
          foregroundColor: AdminColors.text,
          side: const BorderSide(
            color: AdminColors.border,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.settings_outlined,
              size: 19,
            ),

            SizedBox(width: 8),

            Text(
              'Service pricing',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}