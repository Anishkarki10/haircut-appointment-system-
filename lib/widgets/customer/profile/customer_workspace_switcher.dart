// Checks and switches between workspaces while handling the current session.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../repo/customer/customer_workspace_check.dart';
import '../../../screens/admin_home_screen.dart';
import '../../../screens/authentication/login_screen.dart';
import '../../../screens/barber_home_screen.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';
import '../../../viewmodel/registration_review_view_model.dart';
import '../../../viewmodel/shared/shop_view_model.dart';
import '../../../viewmodel/shared/user_view_model.dart';
import 'customer_workspace_signin_sheet.dart';
import '../../shared/app_message.dart';

// The profile opens this sheet when the customer changes workspace.
Future<void> switchCustomerWorkspace(
    BuildContext context,
    Widget customerHome,
    ValueChanged<bool> onSwitching,
    ) async {
  // Get CustomerDiscoverViewModel from customer_discover_view_model.dart through Provider to call its actions.
  final discover = context.read<CustomerDiscoverViewModel>();
  // Get UserViewModel from user_view_model.dart through Provider to call its actions.
  final vm = context.read<UserViewModel>();
  // Get ShopViewModel from shop_view_model.dart through Provider to call its actions.
  final shops = context.read<ShopViewModel>();
  // Get RegistrationReviewViewModel from registration_review_view_model.dart through Provider to call its actions.
  final reviews = context.read<RegistrationReviewViewModel>();
  final navigator = Navigator.of(context);
  if (vm.loading) return;
  // Close the keyboard before starting the next action.
  FocusScope.of(context).unfocus();

  String? signedInRole;
  bool signedOut = false;

  await WorkspaceSignInSheet.show(
    context,
    initialRole: 'Customer',
    onSignIn: (role, email, password) async {
      if (!context.mounted || vm.loading) return 'Please try again shortly.';

      // Complete pending favourite writes before leaving the old account.
      if (!signedOut) {
        try {
          await WorkspaceCheck.verify(email, password, role.toLowerCase());
        } catch (error) {
          if (error.toString().contains('email-not-verified')) {
            return 'Verify the new email before switching. Your current account is still active.';
          }
          // Use the shared AppMessage helper from app_message.dart.
          return AppMessage.friendlyError(error.toString(),
              fallback: 'Could not verify this workspace. Your current account is still active.');
        }
        if (!context.mounted) return 'Please reopen the workspace switcher.';
        await discover.favouriteWrites;
        if (!context.mounted || vm.loading) return 'Please try again shortly.';
        if (shops.loading || shops.saving || reviews.loading) {
          return 'Account data is still loading. Please try again shortly.';
        }

        // Cover the old profile while the accounts are changing.
        onSwitching(true);
        if (!await vm.signOut()) {
          if (context.mounted) onSwitching(false);
          return AppMessage.friendlyError(vm.error,
              fallback: 'Could not sign out. Please try again.');
        }
        signedOut = true;
        shops.clear();
        reviews.clear();
      }

      // The same ViewModel enforces verification, roles and approval.
      final targetRole = role.toLowerCase();
      final success = targetRole == 'admin'
          ? await vm.adminLogin(email, password)
          : await vm.login(email, password, role: targetRole);
      if (!success) {
        if ((vm.error ?? '').contains('email-not-verified')) {
          return 'Verify your email, then retry or return to Login.';
        }
        return 'The previous session ended. Retry or close to log in. '
            '${AppMessage.friendlyError(vm.error)}';
      }

      signedInRole = targetRole;
      return null;
    },
  );

  if (!context.mounted || !navigator.mounted || !signedOut) return;

  // Closing after a failed login must not reopen a signed-out profile.
  Widget home = const LoginScreen();
  Future<void> logout() async {
    if (await vm.signOut() && navigator.mounted) {
      shops.clear();
      reviews.clear();
      navigator.pushAndRemoveUntil(
        // Reuse LoginScreen from login_screen.dart.
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
    }
  }

  if (signedInRole == 'customer') {
    home = customerHome;
  } else if (signedInRole == 'barber') {
    home = BarberHomeScreen(onLogout: logout);
  } else if (signedInRole == 'admin') {
    home = AdminHomeScreen(onLogout: logout);
  }

  navigator.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => home),
        (route) => false,
  );
}
