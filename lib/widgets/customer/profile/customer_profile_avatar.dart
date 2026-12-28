// Displays the profile photo or initials when there is no photo.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/utils/customer/profile/customer_profile_initials.dart';

// Used in both Profile and Edit Profile.
class CustomerProfileAvatar extends StatelessWidget {
  const CustomerProfileAvatar({
    super.key,
    required this.firstName,
    required this.lastName,
    this.photo,
    this.photoUrl,
    this.radius = 27,
    this.fontSize = 13,
    this.fontFamily,
  });

  final String firstName, lastName;
  final Uint8List? photo;
  final String? photoUrl;
  final double radius, fontSize;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    // Use the same round avatar style on profile and edit profile.
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.avatar,
      foregroundImage: photoUrl != null
          ? NetworkImage(photoUrl!)
          : photo == null ? null : MemoryImage(photo!),
      onForegroundImageError: photoUrl == null
          ? null : (error, stack) { /* Keep initials visible. */ },
      child: Text(customerProfileInitials(firstName, lastName), style: TextStyle(
        fontFamily: fontFamily, fontSize: fontSize,
        fontWeight: FontWeight.w700, color: AppColors.primary,
      )),
    );
  }
}
