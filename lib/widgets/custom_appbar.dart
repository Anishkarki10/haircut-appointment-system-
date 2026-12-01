import '../widgets/app_logo.dart';
import 'package:flutter/material.dart';

// Top bar shared by Discover, Map, Bookings and Profile
class CustomAppBar extends StatelessWidget {
  final String role; // "Customer", "Barber" or "Admin"
  final Function(String)? onRoleChanged;

  const CustomAppBar({
    super.key,
    this.role = "Customer",
    this.onRoleChanged,
  });

  // one small chip: Customer / Barber / Admin
  Widget roleChip(String label) {
    bool isSelected = role == label;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (onRoleChanged != null) {
          onRoleChanged!(label);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF141414) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF6B7280),
            letterSpacing: 0.1,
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppLogo(showText: false),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    roleChip("Customer"),
                    roleChip("Barber"),
                    roleChip("Admin"),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
      ],
    );
  }
}