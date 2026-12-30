// Used by Customer · Discover · My Styles.
// Lets the customer return to saved haircut suggestions.
// US54: View and remove saved hairstyles without taking another photo.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/customer_face_scan_styles.dart';
import '../../../constants/app_colors.dart';
import '../../../viewmodel/customer_discover_view_model.dart';
import '../../../viewmodel/customer_face_scan_view_model.dart';
import '../../../viewmodel/user_view_model.dart';
import '../../../widgets/customer/face_scan/customer_face_style_card.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/shared/app_message.dart';
import 'customer_face_style_shops_screen.dart';

class CustomerMyStylesScreen extends StatelessWidget {
  const CustomerMyStylesScreen({super.key, required this.discover});
  final CustomerDiscoverViewModel discover;

  @override
  Widget build(BuildContext context) {
    // The parent passes the same ViewModel so hearts stay synced on both screens.
    final vm = context.watch<CustomerFaceScanViewModel>();
    if (context.watch<UserViewModel>().userId != vm.uid) {
      return const Scaffold(body: Center(child: Text('Please sign in again.')));
    }
    final styles = customerHaircutStyles.where((style) => vm.savedIds.contains(style.id));
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomerPageBody(
        header: CustomerPageHeader(
          title: 'My Styles',
          subtitle: 'Haircuts you saved for later',
          showBack: true,
          onBack: () => Navigator.pop(context),
        ),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            if (vm.loading)
              const Center(child: CircularProgressIndicator())
            else if (vm.stylesError != null) ...[
              Text(vm.stylesError!),
              TextButton(onPressed: vm.load, child: const Text('Retry')),
            ] else if (styles.isEmpty)
              const Text('Tap the heart on a suggested haircut to save it here.')
            else
              for (final style in styles)
                CustomerFaceStyleCard(
                  style: style,
                  saved: true,
                  onSave: vm.saving ? null : () async {
                    final success = await vm.toggleStyle(style.id);
                    if (!success && context.mounted) {
                      AppMessage.show(context, title: 'My Styles', message: 'Could not update your saved styles.',
                          type: MessageType.error);
                    }
                  },
                  onFindShops: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CustomerFaceStyleShopsScreen(style: style, discover: discover, uid: vm.uid),
                  )),
                ),
          ],
        ),
      ),
    );
  }
}
