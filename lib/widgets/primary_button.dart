import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 54,
    this.softShadow = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final bool softShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),

        boxShadow: softShadow && onPressed != null
            ? const [
          BoxShadow(
            color: Color(0x25235F46),
            blurRadius: 24,
            offset: Offset(0, 9),
          ),
        ]
            : [],
      ),

      child: ElevatedButton(
        onPressed: onPressed,

        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,

          disabledBackgroundColor: AppColors.disabled,
          disabledForegroundColor: Colors.white,

          elevation: 0,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),

        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Text(
              label,

              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),

            if (icon != null) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}