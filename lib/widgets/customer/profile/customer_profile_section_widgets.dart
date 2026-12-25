import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';

// The same heading and row are used throughout Profile.
class CustomerProfileHeading extends StatelessWidget {
  const CustomerProfileHeading({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: const TextStyle(
      fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w700,
      color: AppColors.text, letterSpacing: -0.4,
    ));
  }

}
class CustomerProfileRow extends StatelessWidget {
  const CustomerProfileRow({super.key, this.icon, this.image,
    required this.title, required this.subtitle, required this.onTap,
    this.isDanger = false, this.showChevron = true});
  final IconData? icon;
  final String? image;
  final String title, subtitle;
  final VoidCallback? onTap;
  final bool isDanger, showChevron;

  @override
  Widget build(BuildContext context) {
    final color = isDanger ? AppColors.danger : AppColors.text;
    return Column(children: [
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Row(children: [
            if (image != null)
              Image.asset(image!, width: 21, height: 21)
            else
              Icon(icon, size: 21, color: color),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 13,
                  fontWeight: FontWeight.w600, color: color)),
              const SizedBox(height: 6),
              Text(subtitle, style: const TextStyle(fontSize: 11,
                  color: AppColors.secondary, height: 1.4)),
            ])),
            if (showChevron) ...[
              const SizedBox(width: 8),
              Icon(LucideIcons.chevronRight, size: 17, color: color),
            ],
          ]),
        ),
      ),
      const Divider(height: 1, thickness: 1, color: AppColors.border),
    ]);
  }
}
