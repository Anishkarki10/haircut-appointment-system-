import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'app_logo.dart';

class CustomAppBar extends StatelessWidget {
  const CustomAppBar({
    super.key,
    this.role = 'Customer',
    this.onRoleChanged,
  });

  final String role;
  final ValueChanged<String>? onRoleChanged;

  Widget roleChip(String label) {
    final selected = role == label;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,

      onTap: onRoleChanged == null
          ? null
          : () => onRoleChanged!(label),

      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),

        decoration: BoxDecoration(
          color: selected
              ? AppColors.text
              : Colors.transparent,

          borderRadius: BorderRadius.circular(12),
        ),

        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,

            fontWeight: selected
                ? FontWeight.bold
                : FontWeight.w500,

            color: selected
                ? AppColors.surface
                : AppColors.secondary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 10,
          ),

          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AppLogo(showText: false),

              const SizedBox(width: 8),

              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(3),

                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),

                    border: Border.all(
                      color: AppColors.border,
                    ),
                  ),

                  child: FittedBox(
                    fit: BoxFit.scaleDown,

                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final label in [
                          'Customer',
                          'Barber',
                          'Admin',
                        ])
                          roleChip(label),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const Divider(
          height: 1,
          color: AppColors.border,
        ),
      ],
    );
  }
}