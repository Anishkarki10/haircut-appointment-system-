// Displays the profile photo card and the choose or remove photo sheet.
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_avatar.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_panel.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class CustomerEditProfilePhotoCard extends StatelessWidget {
  const CustomerEditProfilePhotoCard({super.key, required this.firstName,
    required this.lastName, required this.selectedPhoto, required this.photoUrl,
    required this.isPickingPhoto, this.onChangePhoto});
  final String firstName, lastName;
  final Uint8List? selectedPhoto;
  final String? photoUrl;
  final bool isPickingPhoto;
  final VoidCallback? onChangePhoto;

  @override
  Widget build(BuildContext context) {
    // Reuse CustomerProfilePanel from customer_profile_panel.dart.
    return CustomerProfilePanel(
      child: Row(
        children: [
          // Reuse CustomerProfileAvatar from customer_profile_avatar.dart.
          CustomerProfileAvatar(
            firstName: firstName, lastName: lastName,
            photo: selectedPhoto, photoUrl: photoUrl,
            radius: 30, fontSize: 15, fontFamily: 'Inter',
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profile photo',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                    height: 1.3,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Saved photos can be viewed by anyone with the link.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AppColors.secondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 40,
            child: OutlinedButton(
              onPressed: onChangePhoto,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.text,
                backgroundColor: AppColors.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                ),
                minimumSize: const Size(64, 40),
                tapTargetSize:
                MaterialTapTargetSize.shrinkWrap,
                side: const BorderSide(
                  color: AppColors.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isPickingPhoto ? 'Loading...' : 'Change',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// The edit screen handles the action returned by this sheet.
class CustomerProfilePhotoSheet extends StatelessWidget {
  const CustomerProfilePhotoSheet({super.key, required this.hasPhoto});
  final bool hasPhoto;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Profile photo', style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(LucideIcons.image, color: AppColors.primary),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.pop(context, 'gallery'),
              ),
              if (hasPhoto)
                ListTile(
                  leading: const Icon(LucideIcons.trash2, color: AppColors.danger),
                  title: const Text('Remove photo', style: TextStyle(color: AppColors.danger)),
                  onTap: () => Navigator.pop(context, 'remove'),
                ),
            ],
          ),
        ),
      );
}
