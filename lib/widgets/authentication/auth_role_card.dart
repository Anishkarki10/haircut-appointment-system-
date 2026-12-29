import 'package:flutter/material.dart';

import '../../constants/shared/app_palette.dart';

// Reusable role selection card for light and dark mode.
class AuthRoleCard extends StatelessWidget {
  const AuthRoleCard({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);

    final color = selected
        ? colors.primary
        : colors.secondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),

        child: Container(
          constraints: const BoxConstraints(minHeight: 80),

          padding: const EdgeInsets.symmetric(
            vertical: 10,
            horizontal: 4,
          ),

          decoration: BoxDecoration(
            color: selected
                ? colors.selected
                : colors.surface,

            borderRadius: BorderRadius.circular(16),

            border: Border.all(
              color: selected
                  ? colors.primary
                  : colors.border,

              width: selected ? 2 : 1,
            ),
          ),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,

            children: [
              Icon(
                icon,
                size: 22,
                color: color,
              ),

              const SizedBox(height: 8),

              Text(
                label,
                textAlign: TextAlign.center,

                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}