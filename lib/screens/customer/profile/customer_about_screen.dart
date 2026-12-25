import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../widgets/shared/app_logo.dart';
import 'customer_privacy_policy_screen.dart';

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

  Widget informationRow(IconData icon, String title, String value) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.text,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(color: AppColors.secondary, fontSize: 13),
      ),
    );
  }

  Widget versionInformation() {
    return FutureBuilder<PackageInfo>(
      future: packageInfo,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Loading app version...'),
                SizedBox(height: 12),
                LinearProgressIndicator(color: AppColors.primary),
              ],
            ),
          );
        }

        final info = snapshot.data;
        if (snapshot.hasError || info == null) {
          return ListTile(
            leading: const Icon(Icons.info_outline, color: AppColors.secondary),
            title: const Text('App version unavailable'),
            trailing: TextButton(
              onPressed: () => setState(() {
                packageInfo = loadPackageInfo();
              }),
              child: const Text('Retry'),
            ),
          );
        }

        return Column(
          children: [
            informationRow(
              Icons.smartphone_outlined,
              'App version',
              info.version.isEmpty ? 'Unavailable' : info.version,
            ),
            const Divider(height: 1, color: AppColors.border),
            informationRow(
              Icons.tag,
              'Build number',
              info.buildNumber.isEmpty ? 'Unavailable' : info.buildNumber,
            ),
          ],
        );
      },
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
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.selected,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                children: [
                  Text(
                    'About KapalTime',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Discover barber shops, explore their services and '
                        'book appointments at a time that suits you.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // ListTile draws its tap ripple on Material, not on Container.
            Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  versionInformation(),
                  const Divider(height: 1, color: AppColors.border),
                  informationRow(
                    Icons.groups_outlined,
                    'Developed by',
                    '39_D_CodeX',
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  ListTile(
                    leading: const Icon(
                      Icons.privacy_tip_outlined,
                      color: AppColors.primary,
                    ),
                    title: const Text(
                      'Privacy Policy',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'How we handle your information',
                      style: TextStyle(
                        color: AppColors.secondary,
                        fontSize: 13,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.secondary,
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const CustomerPrivacyPolicyScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
