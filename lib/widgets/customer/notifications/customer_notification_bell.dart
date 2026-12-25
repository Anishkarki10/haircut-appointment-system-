import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../screens/customer/notifications/customer_notifications_screen.dart';
import '../../../viewmodel/customer/notifications/customer_notification_view_model.dart';
import '../discover/customer_discover_widgets.dart';

class CustomerNotificationBell extends StatelessWidget {
  const CustomerNotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerNotificationViewModel>();
    return DiscoverIconButton(Icons.notifications_none_rounded,
      vm.isCurrent ? () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(value: vm,
            child: const CustomerNotificationsScreen()),
      )) : null,
      tooltip: 'Notifications', count: vm.isCurrent ? vm.unreadCount : 0,
    );
  }
}