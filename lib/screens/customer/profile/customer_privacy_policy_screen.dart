import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/customer/profile/customer_privacy_policy.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_information_layout.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_privacy_policy_widgets.dart';

// The policy is stored in the app, so it also works offline.
class CustomerPrivacyPolicyScreen extends StatelessWidget {
  const CustomerPrivacyPolicyScreen({super.key});

  @override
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
