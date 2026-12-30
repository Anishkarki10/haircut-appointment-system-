// Used by Customer · Profile · Privacy Policy.
// Displays the policy sections from the privacy constants.
// Displays the privacy text stored in the app constants.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/customer_privacy_policy.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_information_layout.dart';
import 'package:haircut_appointment_booking_system/constants/app_colors.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_panel.dart';

// The policy is stored in the app, so it also works offline.
class CustomerPrivacyPolicyScreen extends StatelessWidget {
  const CustomerPrivacyPolicyScreen({super.key});

  @override
  // Reuse CustomerProfileInformationLayout from customer_profile_information_layout.dart.
  Widget build(BuildContext context) => CustomerProfileInformationLayout(
    title: CustomerPrivacyPolicy.title,
    children: [
      const CustomerPrivacyPolicyIntro(),
      const SizedBox(height: 20),
      for (final section in CustomerPrivacyPolicy.sections)
        CustomerPrivacyPolicySection(section: section),
    ],
  );
}

class CustomerPrivacyPolicyIntro extends StatelessWidget {
  const CustomerPrivacyPolicyIntro({super.key});

  @override
  // Reuse CustomerProfileInformationIntro from customer_profile_information_layout.dart.
  Widget build(BuildContext context) => const CustomerProfileInformationIntro(
    icon: Icons.privacy_tip_outlined,
    description: CustomerPrivacyPolicy.introduction,
  );
}

class CustomerPrivacyPolicySection extends StatelessWidget {
  const CustomerPrivacyPolicySection({super.key, required this.section});
  final Map<String, String> section;

  @override
  Widget build(BuildContext context) {
    // Reuse CustomerProfilePanel from customer_profile_panel.dart.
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
