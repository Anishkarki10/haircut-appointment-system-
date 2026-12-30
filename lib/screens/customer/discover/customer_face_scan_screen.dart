// Used by Customer · Discover · Face Scan.
// Shows the privacy choice and the last saved scan result.
// US17–US21, US54–US56: Connect consent, the camera, suggestions and saved scans.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/customer_face_scan_styles.dart';
import '../../../constants/app_colors.dart';
import '../../../model/customer_face_scan_result.dart';
import '../../../model/customer_haircut_style.dart';
import '../../../viewmodel/customer_discover_view_model.dart';
import '../../../viewmodel/customer_face_scan_view_model.dart';
import '../../../viewmodel/user_view_model.dart';
import '../../../widgets/customer/face_scan/customer_face_scan_consent.dart';
import '../../../widgets/customer/face_scan/customer_face_style_card.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/shared/app_message.dart';
import '../../../widgets/shared/primary_button.dart';
import 'customer_face_scan_camera_screen.dart';
import 'customer_face_style_shops_screen.dart';
import 'customer_my_styles_screen.dart';

class CustomerFaceScanScreen extends StatefulWidget {
  const CustomerFaceScanScreen({super.key, required this.discover});
  final CustomerDiscoverViewModel discover;

  @override
  State<CustomerFaceScanScreen> createState() => _CustomerFaceScanScreenState();
}

class _CustomerFaceScanScreenState extends State<CustomerFaceScanScreen> {
  bool openingCamera = false;

  // US17: Consent is needed for every new photo, even if a scan already exists.
  Future<void> startScan() async {
    if (openingCamera) return;
    final vm = context.read<CustomerFaceScanViewModel>();
    setState(() => openingCamera = true);
    try {
      final accepted = await askFaceScanConsent(context);
      if (!mounted || !accepted || context.read<UserViewModel>().userId != vm.uid) return;

      // US18–US19: Open the camera screen and wait for its valid scan result.
      final result = await Navigator.push<CustomerFaceScanResult>(
        context, MaterialPageRoute(builder: (_) => const CustomerFaceScanCameraScreen()),
      );
      if (!mounted || result == null || context.read<UserViewModel>().userId != vm.uid) return;
      final oldPhoto = vm.lastScan?.photo;
      final success = await vm.saveScan(result);
      if (success && oldPhoto != null) await MemoryImage(oldPhoto).evict();
      if (!mounted) return;
      if (success) {
        AppMessage.show(context, title: 'Scan saved', message: 'Your haircut suggestions are ready.',
            type: MessageType.success);
      }
    } finally {
      if (mounted) setState(() => openingCamera = false);
    }
  }

  // US56: Delete the photo and estimated shape only after confirmation.
  Future<void> deleteScan() async {
    final vm = context.read<CustomerFaceScanViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your face scan?'),
        content: const Text('Your saved photo and face shape will be removed from this device. My Styles will stay saved.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete scan'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || context.read<UserViewModel>().userId != vm.uid) return;
    final oldPhoto = vm.lastScan?.photo;
    final success = await vm.deleteScan();
    if (success && oldPhoto != null) await MemoryImage(oldPhoto).evict();
    if (mounted && success) {
      AppMessage.show(context, title: 'Scan deleted', message: 'Your photo and result were removed.',
          type: MessageType.success);
    }
  }

  // Open saved hairstyles without asking for another camera photo.
  void openMyStyles(CustomerFaceScanViewModel vm) {
    // Pass the existing ViewModel to the next route; do not create a second one.
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: vm,
        child: CustomerMyStylesScreen(discover: widget.discover),
      ),
    ));
  }

  // US21: Pass the chosen style and current Discover location to the shop list.
  void findShops(CustomerHaircutStyle style, String uid) {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => CustomerFaceStyleShopsScreen(style: style, discover: widget.discover, uid: uid),
    ));
  }

  // US55: Show the last stored photo and result instead of opening the camera.
  Widget scanSummary(CustomerFaceScanResult scan) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              scan.photo, width: 86, height: 108, fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(width: 86, height: 108, child: Icon(Icons.face)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Estimated face shape', style: TextStyle(color: AppColors.secondary, fontSize: 12)),
              const SizedBox(height: 6),
              Text(scan.shapeLabel, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.primary)),
              const SizedBox(height: 6),
              Text('Last scan: ${scan.scannedAt.toLocal().day}/${scan.scannedAt.toLocal().month}/${scan.scannedAt.toLocal().year}',
                  style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
              const Text('Approximate result', style: TextStyle(color: AppColors.secondary, fontSize: 12)),
            ],
          )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerFaceScanViewModel>();
    final busy = openingCamera || vm.saving || vm.loading;
    if (context.watch<UserViewModel>().userId != vm.uid) {
      return const Scaffold(body: Center(child: Text('Please sign in again.')));
    }
    final scan = vm.lastScan;
    return Scaffold(
      backgroundColor: AppColors.background,
      // Reuse the normal customer page layout and brand colors.
      body: CustomerPageBody(
        header: CustomerPageHeader(
          title: 'Face Scan',
          subtitle: 'Find a haircut that suits you',
          showBack: true,
          onBack: () => Navigator.pop(context),
        ),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            if (vm.loading)
              const Center(child: CircularProgressIndicator(color: AppColors.primary))
            else ...[
              if (scan != null)
                scanSummary(scan)
              else
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(color: AppColors.avatar, borderRadius: BorderRadius.circular(24)),
                  child: const Column(
                    children: [
                      Icon(Icons.face_retouching_natural, size: 58, color: AppColors.primary),
                      SizedBox(height: 14),
                      Text('Discover your face shape', textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.text)),
                      SizedBox(height: 8),
                      Text('Take a front-facing photo to get haircut ideas. Your scan stays on this device.',
                          textAlign: TextAlign.center, style: TextStyle(height: 1.5, color: AppColors.secondary)),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              PrimaryButton(
                label: openingCamera ? 'Opening scan...' : scan == null ? 'Scan my face' : 'Scan again',
                icon: Icons.camera_alt_outlined,
                onPressed: busy ? null : startScan,
              ),
              if (vm.scanError != null) ...[
                const SizedBox(height: 10),
                AppMessage.inlineError(vm.scanError!),
              ],
              if (scan != null || vm.scanError != null)
                TextButton.icon(
                  onPressed: busy ? null : deleteScan,
                  icon: const Icon(Icons.delete_outline),
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  label: const Text('Delete saved photo and result'),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: busy ? null : () => openMyStyles(vm),
                icon: const Icon(Icons.favorite_border),
                label: Text('My Styles (${vm.savedIds.length})'),
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary),
              ),
              if (vm.stylesError != null) ...[
                AppMessage.inlineError(vm.stylesError!),
                TextButton(onPressed: busy ? null : vm.load, child: const Text('Retry saved styles')),
              ],
              if (scan != null) ...[
                const SizedBox(height: 24),
                const Text('Recommended haircuts', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                const Text('Example images and ideas based on your estimated shape.',
                    style: TextStyle(color: AppColors.secondary)),
                const SizedBox(height: 14),
                // US20 & US54: Read the catalog and reuse one card for every style.
                for (final style in stylesForFaceShape(scan.shape))
                  CustomerFaceStyleCard(
                    style: style,
                    saved: vm.savedIds.contains(style.id),
                    onSave: busy || vm.stylesError != null ? null : () async {
                      final success = await vm.toggleStyle(style.id);
                      if (!success && context.mounted) {
                        AppMessage.show(context, title: 'My Styles', message: 'Could not update your saved style.',
                            type: MessageType.error);
                      }
                    },
                    onFindShops: () => findShops(style, vm.uid),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
