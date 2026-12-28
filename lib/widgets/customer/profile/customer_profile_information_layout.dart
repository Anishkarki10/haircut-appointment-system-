// Shares the introductory panel and page layout between About and Privacy Policy.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/navigation_and_layout/customer_page_header.dart';
import 'customer_profile_panel.dart';

// About and Privacy Policy use the same heading and scrolling layout.
class CustomerProfileInformationLayout extends StatelessWidget {
  const CustomerProfileInformationLayout({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    // Reuse CustomerPageBody from customer_page_header.dart.
    body: CustomerPageBody(
      // Reuse CustomerPageHeader from customer_page_header.dart.
      header: CustomerPageHeader(
        title: title,
        showBack: true,
        onBack: () => Navigator.maybePop(context),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: children,
      ),
    ),
  );
}

// Reuse the same small information card with a different icon and description.
class CustomerProfileInformationIntro extends StatelessWidget {
  const CustomerProfileInformationIntro({
    super.key,
    required this.icon,
    required this.description,
  });

  final IconData icon;
  final String description;

  @override
  // Reuse CustomerProfilePanel from customer_profile_panel.dart.
  Widget build(BuildContext context) => CustomerProfilePanel(
    color: AppColors.selected,
    radius: 20,
    padding: const EdgeInsets.all(18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 23,
          backgroundColor: AppColors.avatar,
          child: Icon(icon, color: AppColors.primary, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            description,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
}
