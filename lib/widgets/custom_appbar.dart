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

  Widget roleChip(String label) {
    final selected = role == label;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,

      onTap: () {
        onRoleChanged?.call(label);
      },

      child: Container(
        height: 34,

        padding: const EdgeInsets.symmetric(
          horizontal: 10,
        ),

        alignment: Alignment.center,

        decoration: BoxDecoration(
          color: selected
              ? AppColors.text
              : Colors.transparent,

          borderRadius: BorderRadius.circular(10),
        ),

        child: Text(
          label,

          style: TextStyle(
            fontSize: 11,
            letterSpacing: 0,

            fontWeight: selected
                ? FontWeight.w700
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
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,

              children: [
                const Text(
                  'KapalTime',

                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(width: 8),

                Flexible(
                  child: Container(
                    padding: const EdgeInsets.all(3),

                    decoration: BoxDecoration(
                      color: AppColors.surface,

                      borderRadius:
                      BorderRadius.circular(14),

                      border: Border.all(
                        color: AppColors.border,
                      ),
                    ),

                    child: FittedBox(
                      fit: BoxFit.scaleDown,

                      child: Row(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          roleChip('Customer'),
                          roleChip('Barber'),
                          roleChip('Admin'),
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
            thickness: 1,
            color: AppColors.border,
          ),
        ],
      ),
    );
  }
}