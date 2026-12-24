// Display the current user and the existing account actions.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/app_images.dart';
import '../../model/shared/user_model.dart';
import '../../utils/shared/app_validators.dart';
import '../../widgets/shared/app_message.dart';
import '../../viewmodel/shared/user_view_model.dart';
import '../authentication/login_screen.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({
    super.key,
    required this.user,
    required this.onEditProfile,
    required this.onRemindersChanged,
    required this.onBookingChangesChanged,
    required this.onSwitchWorkspace,
  });

  // Use the same model as registration and edit profile.
  final UserModel user;
  final VoidCallback onEditProfile;
  final VoidCallback onSwitchWorkspace;
  final ValueChanged<bool> onRemindersChanged;
  final ValueChanged<bool> onBookingChangesChanged;

  String get initials {
    final first = user.firstName.trim();
    final last = user.lastName.trim();
    String result = '';
    if (first.isNotEmpty) result += first.characters.first;
    if (last.isNotEmpty) result += last.characters.first;
    return result.isEmpty ? '?' : result.toUpperCase();
  }

  // Account Actions
  Future<void> changePassword(BuildContext context) async {
    if (context.read<UserViewModel>().loading) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _AccountPasswordDialog(isDeleting: false),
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
      builder: (_) => const _AccountPasswordDialog(isDeleting: true),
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
      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          icon: Center(
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.logOut,
                size: 25,
                color: AppColors.primary,
              ),
            ),
          ),
          title: const Text(
            'Sign out?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
              letterSpacing: -0.5,
            ),
          ),
          content: const Text(
            'Are you sure you want to sign out of your account?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.secondary,
              height: 1.5,
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.secondary,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Sign out'),
            ),
          ],
        );
      },
    );

    // Cancel or dismiss: keep the current session.
    if (!context.mounted || confirmed != true) return;
    if (userViewModel.loading) return;

    final navigator = Navigator.of(context);
    final success = await userViewModel.signOut();

    if (success && navigator.mounted) {
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
      AppMessage.show(
        navigator.context,
        title: 'Signed out successfully',
        message: 'You have been signed out of your account.',
        type: MessageType.success,
      );
    } else if (!success && context.mounted) {
      AppMessage.show(
        context,
        title: 'Unable to sign out',
        message: AppMessage.friendlyError(userViewModel.error),
        type: MessageType.error,
      );
    }
  }

  // Reusable Profile UI
  Widget sectionHeading(String title) {
    return Text(title, style: const TextStyle(
      fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w700,
      color: AppColors.text, letterSpacing: -0.4,
    ));
  }

  Widget profileCard(bool loading) {
    String phone = user.contact;
    if (AppValidators.phone(phone) == null) {
      phone = AppValidators.internationalPhone(phone);
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 27,
          backgroundColor: AppColors.avatar,
          foregroundImage: user.profilePhotoUrl != null
              ? NetworkImage(user.profilePhotoUrl!)
              : user.profilePhoto == null ? null : MemoryImage(user.profilePhoto!),
          onForegroundImageError: user.profilePhotoUrl == null
              ? null : (error, stack) { /* Keep initials visible. */ },
          child: Text(initials, style: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary,
          )),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.name, style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.text,
            )),
            const SizedBox(height: 5),
            Text('${user.email} · $phone', style: const TextStyle(
              fontSize: 11, color: AppColors.secondary, height: 1.4,
            )),
            if (user.address.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(LucideIcons.mapPin, size: 13, color: AppColors.secondary),
                const SizedBox(width: 4),
                Expanded(child: Text(user.address, style: const TextStyle(
                  fontSize: 11, color: AppColors.secondary, height: 1.4,
                ))),
              ]),
            ],
          ],
        )),
        const SizedBox(width: 6),
        TextButton(
          onPressed: loading ? null : onEditProfile,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          child: const Text('Edit', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  Widget notificationRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 13,
                fontWeight: FontWeight.w600, color: AppColors.text)),
            const SizedBox(height: 6),
            Text(subtitle, style: const TextStyle(fontSize: 11,
                color: AppColors.secondary, height: 1.4)),
          ])),
          Transform.scale(
            scale: 0.88,
            alignment: Alignment.centerRight,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: Colors.white,
              activeTrackColor: AppColors.primary,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: AppColors.disabled,
              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ]),
      ),
      const Divider(height: 1, thickness: 1, color: AppColors.border),
    ]);
  }

  Widget accountRow({
    IconData? icon,
    String? image,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    bool isDanger = false,
    bool showChevron = true,
  }) {
    final color = isDanger ? AppColors.danger : AppColors.text;
    return Column(children: [
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Row(children: [
            if (image != null)
              Image.asset(image, width: 21, height: 21)
            else
              Icon(icon, size: 21, color: color),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 13,
                  fontWeight: FontWeight.w600, color: color)),
              const SizedBox(height: 6),
              Text(subtitle, style: const TextStyle(fontSize: 11,
                  color: AppColors.secondary, height: 1.4)),
            ])),
            if (showChevron) ...[
              const SizedBox(width: 8),
              Icon(LucideIcons.chevronRight, size: 17, color: color),
            ],
          ]),
        ),
      ),
      const Divider(height: 1, thickness: 1, color: AppColors.border),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final userViewModel = context.watch<UserViewModel>();
    final loading = userViewModel.loading;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(20, 24, 20, 24 + bottomPadding),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('ACCOUNT', style: TextStyle(fontSize: 12,
            fontWeight: FontWeight.w600, color: AppColors.primary, letterSpacing: 1.6)),
        const SizedBox(height: 10),
        const Text('Your profile', style: TextStyle(fontSize: 34,
            fontWeight: FontWeight.w700, color: AppColors.text,
            letterSpacing: -1, height: 1.1)),
        const SizedBox(height: 26),
        profileCard(loading),
        if (loading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(color: AppColors.primary),
        ],
        const SizedBox(height: 30),
        sectionHeading('Notifications'),
        const SizedBox(height: 16),
        notificationRow(title: 'Appointment reminders', subtitle: '24 hours before',
            value: user.appointmentReminders, onChanged: loading ? null : onRemindersChanged),
        notificationRow(title: 'Booking changes', subtitle: 'Confirmations and cancellations',
            value: user.bookingChanges, onChanged: loading ? null : onBookingChangesChanged),
        const SizedBox(height: 30),
        sectionHeading('Account settings'),
        const SizedBox(height: 12),
        // Google-only accounts do not have a KapalTime password.
        if (userViewModel.hasPassword)
          accountRow(icon: LucideIcons.lock, title: 'Change password',
              subtitle: 'Update your account password',
              onTap: loading ? null : () => changePassword(context))
        else if (userViewModel.hasGoogle)
          accountRow(
            image: AppImages.google,
            title: 'Google Sign-In',
            subtitle: 'Password managed by Google',
            onTap: null,
            showChevron: false,
          ),
        accountRow(icon: LucideIcons.trash2, title: 'Delete account',
            subtitle: 'Permanently remove your account', isDanger: true,
            onTap: loading ? null : () => deleteAccount(context)),
        const SizedBox(height: 30),
        sectionHeading('Workspace'),
        const SizedBox(height: 12),
        accountRow(icon: LucideIcons.arrowLeftRight, title: 'Switch workspace',
            subtitle: 'Choose Customer, Barber or Admin',
            onTap: loading ? null : onSwitchWorkspace),
        accountRow(icon: LucideIcons.logOut, title: 'Sign out',
            subtitle: 'Sign out of your account',
            onTap: loading ? null : () => signOut(context)),
      ]),
    );
  }
}

// Reusable Password Dialog
class _AccountPasswordDialog extends StatefulWidget {
  const _AccountPasswordDialog({required this.isDeleting});
  final bool isDeleting;

  @override
  State<_AccountPasswordDialog> createState() => _AccountPasswordDialogState();
}

class _AccountPasswordDialogState extends State<_AccountPasswordDialog>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && visiblePasswords.isNotEmpty) {
      setState(visiblePasswords.clear);
    }
  }

  final formKey = GlobalKey<FormState>();
  final currentController = TextEditingController();
  final newController = TextEditingController();
  final confirmController = TextEditingController();
  final Set<TextEditingController> visiblePasswords = {};
  String? submitError;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    currentController.dispose();
    newController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final userViewModel = context.read<UserViewModel>();
    if (userViewModel.loading) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    final id = userViewModel.userId;
    if (id == null || id.isEmpty) {
      setState(() => submitError = 'Please sign in again');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => submitError = null);

    final bool success;
    if (widget.isDeleting) {
      success = await userViewModel.deleteAccount(id, currentController.text);
    } else {
      success = await userViewModel.changePassword(
        id, currentController.text, newController.text,
      );
    }
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() => submitError = AppMessage.friendlyError(
          userViewModel.error, currentPassword: userViewModel.hasPassword,
          fallback: 'Unable to confirm your account. Please try again.'));
    }
  }

  Widget passwordField({
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
    required bool loading,
  }) {
    OutlineInputBorder fieldBorder(Color color) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12,
          fontWeight: FontWeight.w600, color: AppColors.secondary)),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        readOnly: loading,
        obscureText: !visiblePasswords.contains(controller),
        autovalidateMode: AutovalidateMode.onUserInteraction,
        onChanged: (_) => setState(() => submitError = null),
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: TextInputType.visiblePassword,
        validator: validator,
        style: const TextStyle(fontSize: 14, color: AppColors.text),
        decoration: InputDecoration(
          hintText: 'Enter password',
          suffixIcon: IconButton(
            tooltip: visiblePasswords.contains(controller) ? 'Hide password' : 'Show password',
            onPressed: loading ? null : () => setState(() {
              if (!visiblePasswords.remove(controller)) {
                visiblePasswords.add(controller);
              }
            }),
            icon: Icon(visiblePasswords.contains(controller) ? LucideIcons.eyeOff : LucideIcons.eye, size: 18),
          ),
          hintStyle: const TextStyle(fontSize: 13, color: AppColors.secondary),
          prefixIcon: const Icon(LucideIcons.lock, size: 18, color: AppColors.secondary),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: fieldBorder(AppColors.border),
          enabledBorder: fieldBorder(AppColors.border),
          focusedBorder: fieldBorder(AppColors.primary),
          errorBorder: fieldBorder(AppColors.danger),
          focusedErrorBorder: fieldBorder(AppColors.danger),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<UserViewModel>().loading;
    final isDeleting = widget.isDeleting;
    final useGoogle = isDeleting && !context.watch<UserViewModel>().hasPassword;
    final actionColor = isDeleting ? AppColors.danger : AppColors.primary;

    return PopScope(
      canPop: !loading,
      child: AlertDialog(
        backgroundColor: AppColors.surface,
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: Icon(isDeleting ? LucideIcons.trash2 : LucideIcons.lock,
            color: actionColor, size: 28),
        title: Text(isDeleting ? 'Delete account?' : 'Change password',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700,
                color: AppColors.text, letterSpacing: -0.5)),
        content: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(isDeleting
                    ? (useGoogle ? 'Confirm with your Google account to permanently delete your KapalTime account. This cannot be undone.'
                    : 'Enter your current password to permanently delete your account. This cannot be undone.')
                    : 'Keep your account secure by updating your password.',
                    style: const TextStyle(fontSize: 13, color: AppColors.secondary, height: 1.5)),
                const SizedBox(height: 24),
                if (!useGoogle) passwordField(label: 'Current password', controller: currentController,
                    loading: loading,
                    validator: AppValidators.currentPassword),
                if (!isDeleting) ...[
                  const SizedBox(height: 16),
                  passwordField(label: 'New password', controller: newController, loading: loading,
                      validator: (value) {
                        final error = AppValidators.newPassword(value);
                        if (error != null) return error;
                        if (value == currentController.text) return 'Choose a different password';
                        return null;
                      }),
                  const SizedBox(height: 8),
                  const Text('Use 8–128 characters and a different password.',
                      style: TextStyle(fontSize: 12, color: AppColors.secondary)),
                  const SizedBox(height: 16),
                  passwordField(label: 'Confirm new password', controller: confirmController,
                      loading: loading,
                      validator: (value) => AppValidators.confirmPassword(value, newController.text)),
                ],
                const SizedBox(height: 8),
                if (submitError != null) ...[
                  const SizedBox(height: 12),
                  AppMessage.inlineError(submitError!),
                ],
              ]),
        ),
        actions: [
          TextButton(
            onPressed: loading ? null : () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.secondary)),
          ),
          FilledButton(
            onPressed: loading ? null : submit,
            style: FilledButton.styleFrom(backgroundColor: actionColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(loading ? 'Processing...' : isDeleting ? (useGoogle ? 'Confirm with Google' : 'Delete account') : 'Update password'),
          ),
        ],
      ),
    );
  }
}