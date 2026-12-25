import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../constants/shared/app_colors.dart';
import 'customer_privacy_policy_screen.dart';
import '../../../widgets/customer/profile/customer_about_widgets.dart';
import '../../../widgets/customer/profile/customer_profile_information_layout.dart';

class CustomerAboutScreen extends StatefulWidget {
  const CustomerAboutScreen({super.key, this.packageInfoLoader});

  // Allow the installed version to be replaced by fake data in tests.
  final Future<PackageInfo> Function()? packageInfoLoader;

  @override
  State<CustomerAboutScreen> createState() => _CustomerAboutScreenState();
}

class _CustomerAboutScreenState extends State<CustomerAboutScreen> {
  late Future<PackageInfo> packageInfo;

  @override
  void initState() {
    super.initState();
    packageInfo = loadPackageInfo();
  }

  Future<PackageInfo> loadPackageInfo() async {
    final loader = widget.packageInfoLoader;
    if (loader != null) return loader();
    return PackageInfo.fromPlatform();
  }

  @override
  Widget build(BuildContext context) {
    return CustomerProfileInformationLayout(title: 'About KapalTime', children: [
      const CustomerAboutIntro(),
      const SizedBox(height: 18),
      // ListTile draws its tap ripple on Material, not on Container.
      Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          CustomerAboutVersionInformation(packageInfo: packageInfo,
              onRetry: () {
                final result = loadPackageInfo();
                setState(() {
                  packageInfo = result;
                });
              }),
          const Divider(height: 1, color: AppColors.border),
          const CustomerAboutInformationRow(
            icon: Icons.groups_outlined, title: 'Developed by', value: '39_D_CodeX',
          ),
          const Divider(height: 1, color: AppColors.border),
          CustomerAboutInformationRow(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy', value: 'How we handle your information',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const CustomerPrivacyPolicyScreen(),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }
}
