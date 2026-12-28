// Starts the customer workspace with the providers needed by the navigation screen.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../viewmodel/customer/customer_discover_view_model.dart';
import '../../../viewmodel/customer/notifications/customer_notification_view_model.dart';
import '../../../repo/customer/notifications/customer_notification_repo.dart';
import '../../../viewmodel/shared/shop_view_model.dart';
import 'customer_navigation_screen.dart';

// Login, Google sign-in and Splash already open this screen.
class CustomerDiscoverScreen extends StatelessWidget {
  const CustomerDiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Only the customer tabs need this ViewModel.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) =>
            // Reuse CustomerDiscoverViewModel from customer_discover_view_model.dart.
            CustomerDiscoverViewModel(context.read<ShopViewModel>())),
        ChangeNotifierProvider(create: (_) =>
            // Reuse CustomerNotificationViewModel from customer_notification_view_model.dart.
            CustomerNotificationViewModel(notificationRepo: CustomerNotificationRepo())),
      ],
      // Reuse CustomerNavigationScreen from customer_navigation_screen.dart.
      child: const CustomerNavigationScreen(customerHome: CustomerDiscoverScreen()),
    );
  }
}