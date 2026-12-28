// Displays the form for changing a password or deleting an account.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/utils/shared/app_validators.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/app_message.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/user_view_model.dart';

// Reusable Password Dialog
class CustomerProfileAccountDialog extends StatefulWidget {
  const CustomerProfileAccountDialog({super.key, required this.isDeleting});
  final bool isDeleting;

  @override
  State<CustomerProfileAccountDialog> createState() => _CustomerProfileAccountDialogState();
}

class _CustomerProfileAccountDialogState extends State<CustomerProfileAccountDialog>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    // Set up the initial data or controller when this screen opens.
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
    // Release the controllers and listeners when this object is disposed.
    currentController.dispose();
    newController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  // Checks the input and submits it through the relevant action.
  Future<void> submit() async {
    // Get UserViewModel from user_view_model.dart through Provider to call its actions.
    final userViewModel = context.read<UserViewModel>();
    if (userViewModel.loading) return;
    // Stop here if any form field fails validation.
    if (!(formKey.currentState?.validate() ?? false)) return;
    final id = userViewModel.userId;
    if (id == null || id.isEmpty) {
      setState(() => submitError = 'Please sign in again');
      return;
    }
    // Close the keyboard before starting the next action.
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
    // The screen may have closed while waiting for an async request.
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() => submitError = AppMessage.friendlyError(
          userViewModel.error, currentPassword: userViewModel.hasPassword,
          fallback: 'Unable to confirm your account. Please try again.'));
    }
  }

  // Displays a password entry field with its validation.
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
    // Watch UserViewModel from user_view_model.dart so the UI updates when its data changes.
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
                        // Use the shared AppValidators helper from app_validators.dart.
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
                  // Use the shared AppMessage helper from app_message.dart.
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
