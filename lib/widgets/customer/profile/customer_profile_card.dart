import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/model/shared/user_model.dart';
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
    return CustomerProfilePanel(
      color: AppColors.background,
      child: Row(children: [
        CustomerProfileAvatar(
          firstName: user.firstName, lastName: user.lastName,
          photo: user.profilePhoto, photoUrl: user.profilePhotoUrl,
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.name, style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.text,
            )),
            const SizedBox(height: 5),
            Text('${user.email} · $phone', style: const TextStyle(
              fontSize: 11, color: AppColors.secondary, height: 1.4,
            )),
            if (user.address.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(LucideIcons.mapPin, size: 13, color: AppColors.secondary),
                const SizedBox(width: 4),
                Expanded(child: Text(user.address, style: const TextStyle(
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
