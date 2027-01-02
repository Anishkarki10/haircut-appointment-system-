// Contains the profile summary card, section headings and setting rows.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:haircut_appointment_booking_system/constants/app_colors.dart';
import 'package:haircut_appointment_booking_system/model/user_model.dart';
import 'package:haircut_appointment_booking_system/utils/shared/app_validators.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_avatar.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_panel.dart';

class CustomerProfileCard extends StatelessWidget {
  const CustomerProfileCard({super.key, required this.user, required this.loading,
    required this.onEditProfile});
  final UserModel user;
  final bool loading;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    String phone = user.contact;
    if (AppValidators.phone(phone) == null) {
      phone = AppValidators.internationalPhone(phone);
    }
    // Reuse CustomerProfilePanel from customer_profile_panel.dart.
    return CustomerProfilePanel(
      color: AppColors.background,
      child: Row(children: [
        // Reuse CustomerProfileAvatar from customer_profile_avatar.dart.
        CustomerProfileAvatar(
          firstName: user.firstName, lastName: user.lastName,
          photo: user.profilePhoto, photoUrl: user.profilePhotoUrl,
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.name, style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.text,
            )),
            const SizedBox(height: 5),
            Text('${user.email} · $phone', style: TextStyle(
              fontSize: 11, color: AppColors.secondary, height: 1.4,
            )),
            if (user.address.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(LucideIcons.mapPin, size: 13, color: AppColors.secondary),
                const SizedBox(width: 4),
                Expanded(child: Text(user.address, style: TextStyle(
                  fontSize: 11, color: AppColors.secondary, height: 1.4,
                ))),
              ]),
            ],
          ],
        )),
        const SizedBox(width: 6),
        TextButton(
          onPressed: loading ? null : onEditProfile,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          child: const Text('Edit', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

// The same heading and row are used throughout Profile.
class CustomerProfileHeading extends StatelessWidget {
  const CustomerProfileHeading({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: TextStyle(
      fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w700,
      color: AppColors.text, letterSpacing: -0.4,
    ));
  }
}

class CustomerProfileRow extends StatelessWidget {
  const CustomerProfileRow({super.key, this.icon, this.image,
    required this.title, required this.subtitle, required this.onTap,
    this.isDanger = false, this.showChevron = true, this.trailing});
  final IconData? icon;
  final String? image;
  final String title, subtitle;
  final VoidCallback? onTap;
  final bool isDanger, showChevron;

  // US107: Dark mode uses a switch in the space normally used by the arrow.
  final Widget? trailing;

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
              Text(subtitle, style: TextStyle(fontSize: 11,
                  color: AppColors.secondary, height: 1.4)),
            ])),
            if (trailing != null || showChevron) ...[
              const SizedBox(width: 8),
              trailing ?? Icon(LucideIcons.chevronRight, size: 17, color: color),
            ],
          ]),
        ),
      ),
      Divider(height: 1, thickness: 1, color: AppColors.border),
    ]);
  }
}