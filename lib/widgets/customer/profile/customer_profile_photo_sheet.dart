import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';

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
