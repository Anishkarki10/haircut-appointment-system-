import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class CustomAppBar extends StatelessWidget {
  const CustomAppBar({
    super.key,
    this.role = 'Customer',
    this.onRoleChanged,
  });

  final String role;
  final ValueChanged<String>? onRoleChanged;

  // ---------------- Role Button ----------------

  Widget roleChip(String label) {
    final selected = role == label;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,

      onTap: () {
        onRoleChanged?.call(label);
      },

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,

        height: 28,

        padding: const EdgeInsets.symmetric(
          horizontal: 10,
        ),

        alignment: Alignment.center,

        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),

          // Translucent glass effect
          gradient: selected
              ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,

            colors: [
              AppColors.primary.withValues(alpha: 0.05),
              AppColors.primary.withValues(alpha: 0.12),
            ],
          )
              : null,

          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.16)
                : Colors.transparent,

            width: 0.8,
          ),
        ),

        child: Text(
          label,

          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            letterSpacing: -0.2,

            fontWeight: selected
                ? FontWeight.w600
                : FontWeight.w500,

            color: selected
                ? AppColors.primary
                : AppColors.secondary,
          ),
        ),
      ),
    );
  }

  // ---------------- Role Selector ----------------

  Widget roleSelector() {
    return Container(
      padding: const EdgeInsets.all(3),

      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.025),

        borderRadius: BorderRadius.circular(13),

        border: Border.all(
          color: AppColors.border,
          width: 1,
        ),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          roleChip('Customer'),
          roleChip('Barber'),
          roleChip('Admin'),
        ],
      ),
    );
  }

  // ---------------- Main UI ----------------

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,

      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),

            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                // Existing KapalTime wordmark
                const Text(
                  'KapalTime',

                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(width: 8),

                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,

                    child: roleSelector(),
                  ),
                ),
              ],
            ),
          ),

          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.border,
          ),
        ],
      ),
    );
  }
}