// Used by Customer · Profile.
// Opens account settings, saved reviews and the profile editor.
// Shows the customer profile and links to account, notification and help screens.
import 'package:haircut_appointment_booking_system/widgets/shared/app_theme_switch.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'profile/customer_about_screen.dart';
import 'profile/customer_privacy_policy_screen.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_images.dart';
import '../../model/user_model.dart';
import '../../widgets/shared/app_message.dart';
import '../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../viewmodel/user_view_model.dart';
import '../authentication/login_screen.dart';
import 'profile/customer_my_reviews_screen.dart';
import 'profile/customer_notification_settings_screen.dart';
import '../../viewmodel/customer_notification_view_model.dart';
import '../../widgets/customer/profile/customer_profile_widgets.dart';
import '../../widgets/customer/profile/customer_profile_account_dialog.dart';
import '../../widgets/customer/profile/customer_profile_signout_dialog.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({
    super.key,
    required this.user,
    required this.onEditProfile,
    required this.onSwitchWorkspace,
    required this.onSignOut,
  });

  // Use the same model as registration and edit profile.
  final UserModel user;
  final VoidCallback onEditProfile;
  final VoidCallback onSwitchWorkspace;
  final Future<void> Function() onSignOut;

  // Account Actions
  Future<void> changePassword(BuildContext context) async {
    if (context.read<UserViewModel>().loading) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      // Reuse CustomerProfileAccountDialog from customer_profile_account_dialog.dart.
      builder: (_) => const CustomerProfileAccountDialog(isDeleting: false),
    );
    if (confirmed == true && context.mounted) {
      // Use the shared AppMessage helper from app_message.dart.
      AppMessage.show(context, title: 'Password updated',
          message: 'Your new password has been saved.', type: MessageType.success);
    }
  }

  // Asks for confirmation and verifies the customer before account deletion.
  // Ask for confirmation before the account request goes to UserViewModel.
  Future<void> deleteAccount(BuildContext context) async {
    if (context.read<UserViewModel>().loading) return;
    // Keep the navigator because clearing the user can remove this screen.
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const CustomerProfileAccountDialog(isDeleting: true),
    );
    if (confirmed == true && navigator.mounted) {
      navigator.pushAndRemoveUntil(
        // Reuse LoginScreen from login_screen.dart.
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
      AppMessage.show(
        navigator.context,
        title: 'Account deleted successfully',
        message: 'Your account has been deleted.',
        type: MessageType.success,
      );
    }
  }

  // Ends the current sign-in session.
  // The parent handles the session after the confirmation dialog closes.
  Future<void> signOut(BuildContext context) async {
    // Get UserViewModel from user_view_model.dart through Provider to call its actions.
    final userViewModel = context.read<UserViewModel>();
    if (userViewModel.loading) return;

    final confirmed = await showDialog<bool>(
      context: context,
      // Reuse CustomerProfileSignOutDialog from customer_profile_signout_dialog.dart.
      builder: (_) => const CustomerProfileSignOutDialog(),
    );

    // Cancel or dismiss: keep the current session.
    if (!context.mounted || confirmed != true) return;
    if (userViewModel.loading) return;

    await onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    // Watch UserViewModel from user_view_model.dart so the UI updates when its data changes.
    final userViewModel = context.watch<UserViewModel>();
    final loading = userViewModel.loading;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(18, 14, 18, 24 + bottomPadding),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Reuse CustomerPageHeader from customer_page_header.dart.
        const CustomerPageHeader(
          title: 'Your profile',
          eyebrow: 'ACCOUNT',
        ),
        const SizedBox(height: 18),
        // Reuse CustomerProfileCard from customer_profile_widgets.dart.
        CustomerProfileCard(user: user, loading: loading, onEditProfile: onEditProfile),
        if (loading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(color: AppColors.primary),
        ],
        const SizedBox(height: 30),
        // Reuse CustomerProfileHeading from customer_profile_widgets.dart.
        const CustomerProfileHeading(title: 'Notifications'),
        const SizedBox(height: 16),
        // Reuse CustomerProfileRow from customer_profile_widgets.dart.
        CustomerProfileRow(icon: Icons.notifications_none_rounded,
            title: 'Notification settings', subtitle: 'Choose which alerts to receive',
            onTap: loading ? null : () {
              // Get CustomerNotificationViewModel from customer_notification_view_model.dart through Provider to call its actions.
              final vm = context.read<CustomerNotificationViewModel>();
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(value: vm,
                    // Reuse CustomerNotificationSettingsScreen from customer_notification_settings_screen.dart.
                    child: const CustomerNotificationSettingsScreen()),
              ));
            }),
        const SizedBox(height: 30),
        const CustomerProfileHeading(title: 'Reviews'),
        CustomerProfileRow(icon: Icons.star_outline_rounded, title: 'My reviews',
            subtitle: 'Ratings and feedback from your visits',
            onTap: loading ? null : () => Navigator.push(context, MaterialPageRoute(
              // Reuse CustomerMyReviewsScreen from customer_my_reviews_screen.dart.
              builder: (_) => const CustomerMyReviewsScreen(),
            ))),
        const SizedBox(height: 30),
        const CustomerProfileHeading(title: 'Account settings'),
        const SizedBox(height: 12),
        // Google-only accounts do not have a KapalTime password.
        if (userViewModel.hasPassword)
          CustomerProfileRow(icon: LucideIcons.lock, title: 'Change password',
              subtitle: 'Update your account password',
              onTap: loading ? null : () => changePassword(context))
        else if (userViewModel.hasGoogle)
          CustomerProfileRow(
            image: AppImages.google,
            title: 'Google Sign-In',
            subtitle: 'Password managed by Google',
            onTap: null,
            showChevron: false,
          ),
        CustomerProfileRow(icon: LucideIcons.trash2, title: 'Delete account',
            subtitle: 'Permanently remove your account', isDanger: true,
            onTap: loading ? null : () => deleteAccount(context)),
        const SizedBox(height: 30),
        const CustomerProfileHeading(title: 'Help & information'),
        const SizedBox(height: 12),
        CustomerProfileRow(
          icon: Icons.privacy_tip_outlined,
          title: 'Privacy Policy',
          subtitle: 'How KapalTime handles your information',
          onTap: loading ? null : () {
            Navigator.push(
              context,
              MaterialPageRoute(
                // Reuse CustomerPrivacyPolicyScreen from customer_privacy_policy_screen.dart.
                builder: (_) => const CustomerPrivacyPolicyScreen(),
              ),
            );
          },
        ),
        // US107: Allow customers to change the app appearance.
        AppThemeSwitch(enabled: !loading),

        const SizedBox(height: 12),
        CustomerProfileRow(
          icon: Icons.info_outline,
          title: 'About KapalTime',
          subtitle: 'App information and version',
          onTap: loading ? null : () {
            Navigator.push(
              context,
              MaterialPageRoute(
                // Reuse CustomerAboutScreen from customer_about_screen.dart.
                builder: (_) => const CustomerAboutScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 30),
        const CustomerProfileHeading(title: 'Workspace'),
        const SizedBox(height: 12),
        CustomerProfileRow(icon: LucideIcons.arrowLeftRight, title: 'Switch workspace',
            subtitle: 'Choose Customer, Barber or Admin',
            onTap: loading ? null : onSwitchWorkspace),
        CustomerProfileRow(icon: LucideIcons.logOut, title: 'Sign out',
            subtitle: 'Sign out of your account',
            onTap: loading ? null : () => signOut(context)),
      ]),
    );
  }
}