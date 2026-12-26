import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../screens/admin_home_screen.dart';
import '../../screens/barber_home_screen.dart';
import '../../screens/customer/navigation/customer_discover_screen.dart';
import '../../viewmodel/registration_review_view_model.dart';
import '../../viewmodel/shared/shop_view_model.dart';
import '../../viewmodel/shared/user_view_model.dart';

// Called only after the ViewModel has checked the signed-in role.
class AuthNavigation {
  static Widget home(BuildContext context, String? role, Widget login) {
    if (role == 'customer') return const CustomerDiscoverScreen();
    if (role != 'barber' && role != 'admin') return login;

    final navigator = Navigator.of(context);
    final user = context.read<UserViewModel>();
    final reviews = context.read<RegistrationReviewViewModel>();
    final shops = context.read<ShopViewModel>();

    Future<void> logout() async {
      if (await user.signOut() && navigator.mounted) {
        reviews.clear();
        shops.clear();
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => login),
              (route) => false,
        );
      }
    }

    if (role == 'barber') {
      return BarberHomeScreen(onLogout: logout);
    }
    return AdminHomeScreen(onLogout: logout);
  }
}