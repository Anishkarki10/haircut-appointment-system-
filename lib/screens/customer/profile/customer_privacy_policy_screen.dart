import 'package:flutter/material.dart';

import '../../../constants/customer/profile/customer_privacy_policy.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../widgets/shared/app_logo.dart';

// The policy is stored in the app, so it also works offline.
class CustomerPrivacyPolicyScreen extends StatelessWidget {
  const CustomerPrivacyPolicyScreen({super.key});

  Widget policySection(Map<String, String> section) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const AppLogo(size: 34, showText: false),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.selected,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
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
            ),
            const SizedBox(height: 20),
            for (final section in CustomerPrivacyPolicy.sections)
              policySection(section),
          ],
        ),
      ),
    );
  }
}
