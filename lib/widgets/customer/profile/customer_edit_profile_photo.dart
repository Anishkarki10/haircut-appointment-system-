// Customer · Edit profile · Photo preview and gallery options.
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/app_colors.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_avatar.dart';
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
    final hasPhoto = selectedPhoto != null || photoUrl != null;
    final action = isPickingPhoto ? 'Opening gallery…'
        : hasPhoto ? 'Change photo' : 'Add photo';

    // The photo, camera badge and label all open the same photo options.
    return Column(children: [
      Semantics(
        button: true,
        enabled: onChangePhoto != null,
        label: action,
        onTap: onChangePhoto,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onChangePhoto,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Stack(children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                    ),
                    child: CustomerProfileAvatar(
                      firstName: firstName,
                      lastName: lastName,
                      photo: selectedPhoto,
                      photoUrl: photoUrl,
                      radius: 43,
                      fontSize: 25,
                      fontFamily: 'Inter',
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary,
                        border: Border.all(color: AppColors.background, width: 3),
                      ),
                      child: isPickingPhoto
                          ? SizedBox.square(
                        dimension: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.onPrimary,
                        ),
                      )
                          : Icon(Icons.photo_camera_outlined, size: 17,
                          color: AppColors.onPrimary),
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                Text(action, textAlign: TextAlign.center, style: TextStyle(
                  color: AppColors.primary, fontSize: 14, fontWeight: FontWeight.w600,
                )),
              ]),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: Text('Anyone with the link can view your saved photo.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.secondary),
        ),
      ),
    ]);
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
          Text('Profile photo', style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 16),
          ListTile(
            leading: Icon(LucideIcons.image, color: AppColors.primary),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(context, 'gallery'),
          ),
          if (hasPhoto)
            ListTile(
              leading: Icon(LucideIcons.trash2, color: AppColors.danger),
              title: Text('Remove photo', style: TextStyle(color: AppColors.danger)),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
        ],
      ),
    ),
  );
}