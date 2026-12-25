import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/constants/customer/profile/customer_privacy_policy.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_panel.dart';

class CustomerPrivacyPolicyIntro extends StatelessWidget {
  const CustomerPrivacyPolicyIntro({super.key});

  @override
  Widget build(BuildContext context) => CustomerProfilePanel(
    padding: const EdgeInsets.all(22),
    color: AppColors.selected,
    radius: 24,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CircleAvatar(
          radius: 26,
          backgroundColor: AppColors.avatar,
          child: Icon(
            Icons.privacy_tip_outlined,
            color: AppColors.primary,
            size: 28,
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: const Text(
            CustomerPrivacyPolicy.title,
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 25,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          CustomerPrivacyPolicy.introduction,
          style: TextStyle(
            fontSize: 14,
            height: 1.6,
            color: AppColors.text,
          ),
        ),
      ],
    ),
  );
}

class CustomerPrivacyPolicySection extends StatelessWidget {
  const CustomerPrivacyPolicySection({super.key, required this.section});
  final Map<String, String> section;

  @override
  Widget build(BuildContext context) {
    return CustomerProfilePanel(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              section['title']!,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            section['body']!,
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: AppColors.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
