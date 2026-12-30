// Used by Customer · Profile · About.
// Shows the app version and links to the privacy policy.
// Shows app information and loads the installed version and build number.
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../constants/app_colors.dart';
import 'customer_privacy_policy_screen.dart';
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
    // Set up the initial data or controller when this screen opens.
    packageInfo = loadPackageInfo();
  }

  // Reads the installed version using PackageInfo.
  // Read the installed app version so the About page stays accurate after an update.
  Future<PackageInfo> loadPackageInfo() async {
    final loader = widget.packageInfoLoader;
    if (loader != null) return loader();
    return PackageInfo.fromPlatform();
  }

  @override
  Widget build(BuildContext context) {
    // Reuse CustomerProfileInformationLayout from customer_profile_information_layout.dart.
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
                // Reuse CustomerPrivacyPolicyScreen from customer_privacy_policy_screen.dart.
                builder: (_) => const CustomerPrivacyPolicyScreen(),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class CustomerAboutIntro extends StatelessWidget {
  const CustomerAboutIntro({super.key});

  @override
  // Reuse CustomerProfileInformationIntro from customer_profile_information_layout.dart.
  Widget build(BuildContext context) => const CustomerProfileInformationIntro(
    icon: Icons.info_outline_rounded,
    description: 'Discover barber shops, explore their services and '
        'book appointments at a time that suits you.',
  );
}

class CustomerAboutInformationRow extends StatelessWidget {
  const CustomerAboutInformationRow({super.key, required this.icon,
    required this.title, required this.value, this.onTap});
  final IconData icon;
  final String title, value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      onTap: onTap,
      trailing: onTap == null ? null : const Icon(Icons.chevron_right, color: AppColors.secondary),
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
}

class CustomerAboutVersionInformation extends StatelessWidget {
  const CustomerAboutVersionInformation({super.key, required this.packageInfo,
    required this.onRetry});
  final Future<PackageInfo> packageInfo;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // Show the current loading, error or result state of the request.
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
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          );
        }

        return Column(
          children: [
            CustomerAboutInformationRow(
              icon: Icons.smartphone_outlined,
              title: 'App version',
              value: info.version.isEmpty ? 'Unavailable' : info.version,
            ),
            const Divider(height: 1, color: AppColors.border),
            CustomerAboutInformationRow(
              icon: Icons.tag,
              title: 'Build number',
              value: info.buildNumber.isEmpty ? 'Unavailable' : info.buildNumber,
            ),
          ],
        );
      },
    );
  }
}
