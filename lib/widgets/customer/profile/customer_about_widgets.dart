import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/profile/customer_profile_panel.dart';

class CustomerAboutIntro extends StatelessWidget {
  const CustomerAboutIntro({super.key});

  @override
  Widget build(BuildContext context) => const CustomerProfilePanel(
    color: AppColors.selected,
    radius: 24,
    padding: EdgeInsets.all(24),
    child: Column(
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
