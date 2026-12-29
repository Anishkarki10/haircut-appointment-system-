// Used by Customer · Profile · Notification Settings.
// Updates which alerts the customer wants to receive.
// Lets the customer choose which types of notifications to receive.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../constants/app_colors.dart';
import '../../../model/customer_notification.dart';
import '../../../viewmodel/customer_notification_view_model.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';

class CustomerNotificationSettingsScreen extends StatelessWidget {
  const CustomerNotificationSettingsScreen({super.key});

  Widget setting(CustomerNotificationViewModel vm, CustomerNotificationType type,
      String title, String subtitle) {
    return SwitchListTile(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      value: vm.enabled(type),
      activeThumbColor: AppColors.primary,
      onChanged: vm.loading || !vm.isCurrent ? null : (value) => vm.setEnabled(type, value),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Watch CustomerNotificationViewModel from customer_notification_view_model.dart so the UI updates when its data changes.
    final vm = context.watch<CustomerNotificationViewModel>();
    return Scaffold(
      backgroundColor: AppColors.background,
      // Reuse CustomerPageBody from customer_page_header.dart.
      body: CustomerPageBody(
        // Reuse CustomerPageHeader from customer_page_header.dart.
        header: CustomerPageHeader(title: 'Notification settings', showBack: true,
            onBack: () => Navigator.pop(context)),
        child: !vm.isCurrent ? const Center(child: Text('Sign in first.')) : ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Card(
              elevation: 0,
              color: AppColors.surface,
              child: Column(children: [
                setting(vm, CustomerNotificationType.reminder, 'Appointment reminders',
                    '24 hours before a confirmed visit'),
                const Divider(height: 1, color: AppColors.border),
                setting(vm, CustomerNotificationType.confirmation, 'Booking confirmations',
                    'Confirmed or declined bookings'),
                const Divider(height: 1, color: AppColors.border),
                setting(vm, CustomerNotificationType.change, 'Appointment changes',
                    'Cancellations and changes to your booking'),
                const Divider(height: 1, color: AppColors.border),
                setting(vm, CustomerNotificationType.review, 'Review reminders',
                    'A prompt after a completed visit'),
              ]),
            ),
            const Padding(padding: EdgeInsets.all(12),
                child: Text('Your preferences are saved for this account on this device. '
                    'Allow notifications in your phone settings to receive device alerts.',
                    style: TextStyle(color: AppColors.secondary))),
            if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
              OutlinedButton(
                onPressed: vm.loading || !vm.enabled(CustomerNotificationType.reminder)
                    ? null : vm.enablePreciseReminders,
                child: const Text('Allow precise reminders'),
              ),
            if (vm.error != null)
              TextButton(onPressed: vm.retry, child: Text(vm.error!)),
            if (vm.deliveryError != null) Text(vm.deliveryError!),
          ],
        ),
      ),
    );
  }
}