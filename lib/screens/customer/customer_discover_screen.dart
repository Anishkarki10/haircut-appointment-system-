import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/customer/customer_discover_view_model.dart';
import '../../viewmodel/shared/shop_view_model.dart';
import 'customer_navigation_screen.dart';

// Login, Google sign-in and Splash already open this screen.
class CustomerDiscoverScreen extends StatelessWidget {
  const CustomerDiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Only the customer tabs need this ViewModel.
    return ChangeNotifierProvider(
      create: (context) => CustomerDiscoverViewModel(context.read<ShopViewModel>()),
      child: const CustomerNavigationScreen(customerHome: CustomerDiscoverScreen()),
    );
  }
}