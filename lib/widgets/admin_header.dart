import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import 'admin_theme_button.dart';

class AdminHeader extends StatelessWidget {
  final ValueChanged<String>? onRoleTap;
  final VoidCallback? onLogout;

  const AdminHeader({
    super.key,
    this.onRoleTap,
    this.onLogout,
  });

  Widget buildRole(String name, bool isSelected) {
    return GestureDetector(
      onTap: isSelected ? null : () => onRoleTap?.call(name),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AdminColors.darkBlue
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          name,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isSelected
                ? Colors.white // darkBlue stays dark in both themes
                : AdminColors.secondary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AdminColors.border),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'KapalTime',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: AdminColors.green,
            ),
          ),

          const SizedBox(width: 12),

          // Shrink the role switch on narrow phones instead of overflowing.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  border: Border.all(color: AdminColors.border),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    buildRole('Customer', false),
                    buildRole('Salon', false),
                    buildRole('Admin', true),
                  ],
                ),
              ),
            ),
          ),

          const AdminThemeButton(),
          if (onLogout != null)
            IconButton(
              tooltip: 'Log out',
              visualDensity: VisualDensity.compact,
              onPressed: onLogout,
              icon: Icon(Icons.logout, size: 20, color: AdminColors.secondary),
            ),
        ],
      ),
    );
  }
}