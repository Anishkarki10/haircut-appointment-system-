// Used by Customer · Discover · Notifications.
// Opens the appointment or action linked to a customer alert.
// Shows the notification inbox and opens the related booking or review.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../constants/app_colors.dart';
import '../../../model/customer_notification.dart';
import '../../../utils/customer/notifications/customer_notification_navigation.dart';
import '../../../viewmodel/customer_notification_view_model.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/customer/notifications/customer_notification_card.dart';
import '../booking/customer_booking_service_screen.dart';
import '../profile/customer_notification_settings_screen.dart';

class CustomerNotificationsScreen extends StatelessWidget {
  const CustomerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Watch CustomerNotificationViewModel from customer_notification_view_model.dart so the UI updates when its data changes.
    final vm = context.watch<CustomerNotificationViewModel>();
    final notices = vm.notices;
    return Scaffold(
      backgroundColor: AppColors.background,
      // Reuse CustomerPageBody from customer_page_header.dart.
      body: CustomerPageBody(
        // Reuse CustomerPageHeader from customer_page_header.dart.
        header: CustomerPageHeader(title: 'Notifications', showBack: true,
            onBack: () => Navigator.pop(context),
            // Reuse CustomerHeaderButton from customer_page_header.dart.
            action: CustomerHeaderButton(icon: Icons.tune_rounded, tooltip: 'Settings',
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => ChangeNotifierProvider.value(value: vm,
                      // Reuse CustomerNotificationSettingsScreen from customer_notification_settings_screen.dart.
                      child: const CustomerNotificationSettingsScreen()),
                )))),
        child: !vm.isCurrent
            ? const Center(child: Text('Sign in to view notifications.'))
            : vm.loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
          onRefresh: vm.retry,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(18),
            children: [
              if (vm.error != null)
                TextButton(onPressed: vm.retry, child: Text(vm.error!)),
              if (vm.deliveryError != null)
                Text(vm.deliveryError!, style: const TextStyle(color: AppColors.secondary)),
              Row(children: [
                Expanded(child: Text('${vm.unreadCount} unread',
                    style: const TextStyle(fontWeight: FontWeight.w600))),
                TextButton(onPressed: vm.unreadCount == 0 ? null : vm.markAllRead,
                    child: const Text('Mark all read')),
              ]),
              if (notices.isEmpty)
                const Padding(padding: EdgeInsets.only(top: 64),
                    child: Center(child: Text('No notifications yet.'))),
              for (final notice in notices)
                // Reuse CustomerNotificationCard from customer_notification_card.dart.
                CustomerNotificationCard(
                  key: ValueKey(notice.id), notice: notice,
                  onOpen: () async {
                    await vm.markRead(notice.id);
                    if (!context.mounted || !vm.isCurrent) return;
                    final booking = vm.appointment(notice.appointmentId);
                    if (booking == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Connect to load the appointment.')));
                      return;
                    }
                    await openCustomerNotification(context, booking,
                        review: notice.type == CustomerNotificationType.review);
                  },
                  onDismiss: notice.type == CustomerNotificationType.review
                      ? () => vm.dismiss(notice.id) : null,
                  onRebook: vm.appointment(notice.appointmentId)?.cancelledBySalon == true
                      ? () async {
                    final booking = vm.appointment(notice.appointmentId);
                    if (booking == null || !vm.isCurrent) return;
                    await vm.markRead(notice.id);
                    if (!context.mounted || !vm.isCurrent) return;
                    await Navigator.push(context, MaterialPageRoute(
                      // Reuse CustomerBookingServiceScreen from customer_booking_service_screen.dart.
                      builder: (_) => CustomerBookingServiceScreen(
                        previousBarberId: booking.barberId,
                        previousServiceIds: booking.serviceIds,
                      ),
                    ));
                  } : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
