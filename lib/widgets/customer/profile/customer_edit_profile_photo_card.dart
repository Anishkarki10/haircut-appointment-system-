import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_avatar.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_panel.dart';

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
    return CustomerProfilePanel(
      child: Row(
        children: [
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
