import '../customer_report_problem_screen.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'customer_about_screen.dart';
import 'customer_privacy_policy_screen.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../constants/shared/app_images.dart';
import '../../../model/shared/user_model.dart';
import '../../../widgets/shared/app_message.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../viewmodel/shared/user_view_model.dart';
import '../../authentication/login_screen.dart';
import '../reviews/customer_my_reviews_screen.dart';
import '../notifications/customer_notification_settings_screen.dart';
import '../../../viewmodel/customer/notifications/customer_notification_view_model.dart';
import '../../../widgets/customer/profile/customer_profile_widgets.dart';
import '../../../widgets/customer/profile/customer_profile_account_dialog.dart';
import '../../../widgets/customer/profile/customer_profile_signout_dialog.dart';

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
      builder: (_) => const CustomerProfileAccountDialog(isDeleting: false),
    );
    if (confirmed == true && context.mounted) {
      AppMessage.show(context, title: 'Password updated',
          message: 'Your new password has been saved.', type: MessageType.success);
    }
  }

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

  Future<void> signOut(BuildContext context) async {
    final userViewModel = context.read<UserViewModel>();
    if (userViewModel.loading) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const CustomerProfileSignOutDialog(),
    );

    // Cancel or dismiss: keep the current session.
    if (!context.mounted || confirmed != true) return;
    if (userViewModel.loading) return;

    await onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    final userViewModel = context.watch<UserViewModel>();
    final loading = userViewModel.loading;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(18, 14, 18, 24 + bottomPadding),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const CustomerPageHeader(
          title: 'Your profile',
          eyebrow: 'ACCOUNT',
        ),
        const SizedBox(height: 18),
        CustomerProfileCard(user: user, loading: loading, onEditProfile: onEditProfile),
        if (loading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(color: AppColors.primary),
        ],
        const SizedBox(height: 30),
        const CustomerProfileHeading(title: 'Notifications'),
        const SizedBox(height: 16),
        CustomerProfileRow(icon: Icons.notifications_none_rounded,
            title: 'Notification settings', subtitle: 'Choose which alerts to receive',
            onTap: loading ? null : () {
              final vm = context.read<CustomerNotificationViewModel>();
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(value: vm,
                    child: const CustomerNotificationSettingsScreen()),
              ));
            }),
        const SizedBox(height: 30),
        const CustomerProfileHeading(title: 'Reviews'),
        CustomerProfileRow(icon: Icons.star_outline_rounded, title: 'My reviews',
            subtitle: 'Ratings and feedback from your visits',
            onTap: loading ? null : () => Navigator.push(context, MaterialPageRoute(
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
                builder: (_) => const CustomerPrivacyPolicyScreen(),
              ),
            );
          },
        ),
        CustomerProfileRow(
          icon: Icons.info_outline,
          title: 'About KapalTime',
          subtitle: 'App information and version',
          onTap: loading ? null : () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CustomerAboutScreen(),
              ),
            );
          },
        ),
        CustomerProfileRow(
          icon: Icons.feedback_outlined,
          title: 'Report a problem',
          subtitle: 'Tell us about an issue you experienced',
          onTap: loading ? null : () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CustomerReportProblemScreen(
                  customerId: user.id,
                ),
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
