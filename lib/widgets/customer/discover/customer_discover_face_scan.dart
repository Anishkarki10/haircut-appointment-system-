// US17–US21, US54–US56: Open the customer's Face Scan feature from Discover.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../repo/customer/face_scan/customer_face_scan_repo.dart';
import '../../../screens/customer/face_scan/customer_face_scan_screen.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';
import '../../../viewmodel/customer/face_scan/customer_face_scan_view_model.dart';
import '../../../viewmodel/shared/user_view_model.dart';
import '../../shared/app_message.dart';

class DiscoverFaceScan extends StatelessWidget {
  const DiscoverFaceScan({super.key});

  // Reuse the current account and Discover location, but keep scan data in its own ViewModel.
  // Open the existing privacy and results screen before using the camera.
  void openFaceScan(BuildContext context) {
    final uid = context.read<UserViewModel>().userId;
    if (uid == null || uid.isEmpty) {
      AppMessage.show(context, title: 'Sign in required', message: 'Sign in to save your face scan.');
      return;
    }
    final discover = context.read<CustomerDiscoverViewModel>();
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => CustomerFaceScanViewModel(uid, CustomerFaceScanRepo())..load(),
        child: CustomerFaceScanScreen(discover: discover),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    // Keep the scan shortcut compact so shops stay visible below it.
    return Material(
      color: AppColors.selected,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => openFaceScan(context),
        leading: const SizedBox.square(
          dimension: 32,
          child: Stack(alignment: Alignment.center, children: [
            Icon(Icons.crop_free_rounded, size: 32, color: AppColors.primary),
            Icon(Icons.sentiment_satisfied_alt_rounded, size: 18, color: AppColors.primary),
          ]),
        ),
        title: const Text('Face Scan', style: TextStyle(
          color: AppColors.primary, fontWeight: FontWeight.w700,
        )),
        subtitle: const Text('Find your next hairstyle', style: TextStyle(color: AppColors.secondary, fontSize: 13)),
        trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
      ),
    );
  }
}