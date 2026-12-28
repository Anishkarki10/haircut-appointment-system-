// Reuse the email field and send the reset request through the ViewModel.
// Lets the user request a password reset link and resend it after a short wait.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../constants/shared/app_colors.dart';
import '../../widgets/shared/app_message.dart';
import '../../viewmodel/shared/user_view_model.dart';
import '../../widgets/authentication/auth_layout.dart';
import '../../widgets/authentication/auth_reset_confirmation.dart';
import '../../utils/authentication/auth_cooldown.dart';
import '../../widgets/shared/validated_fields.dart';
import '../../widgets/shared/primary_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final emailController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  // Reuse AuthCooldown from auth_cooldown.dart.
  final cooldown = AuthCooldown();
  String get emailKey => (requestedEmail ?? emailController.text).trim().toLowerCase();
  int get secondsLeft => cooldown.remaining(emailKey);
  String? requestedEmail;
  bool sending = false;

  @override
  void initState() {
    super.initState();
    // Set up the initial data or controller when this screen opens.
    emailController.text = widget.initialEmail;
    emailController.addListener(syncCooldown);
  }

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    cooldown.dispose();
    emailController.removeListener(syncCooldown);
    emailController.dispose();
    super.dispose();
  }

  // Both the button and the confirmation use the same email deadline.
  void syncCooldown() {
    // The screen may have closed while waiting for an async request.
    if (!mounted) return;
    setState(() {});
    cooldown.watch(() => emailKey, () {
      if (mounted) setState(() {});
    });
  }

  // Requests a password reset link for the entered email.
  Future<void> sendResetLink() async {
    // Get UserViewModel from user_view_model.dart through Provider to call its actions.
    final userViewModel = context.read<UserViewModel>();
    if (sending || userViewModel.loading || secondsLeft > 0) return;
    // A resend uses the previously submitted address, not an editable field.
    if (requestedEmail == null && !(formKey.currentState?.validate() ?? false)) {
      return;
    }
    final email = requestedEmail ?? emailController.text.trim();
    // Close the keyboard before starting the next action.
    FocusScope.of(context).unfocus();
    setState(() => sending = true);

    final success = await userViewModel.forgetPassword(email);
    if (!mounted) return;
    final error = userViewModel.error ?? '';
    // Keep account-specific failures indistinguishable from accepted requests.
    final accepted = success || error.contains('user-not-found') ||
        error.contains('user-disabled');
    setState(() {
      sending = false;
      final connectionFailed = error.contains('network-request-failed') ||
          error.contains('TimeoutException') || error.contains('SocketException');
      if (accepted || !connectionFailed) {
        cooldown.start(email);
      }
      if (accepted) requestedEmail = email;
    });
    syncCooldown();
    // Use the shared AppMessage helper from app_message.dart.
    AppMessage.show(
      context,
      title: accepted ? 'Reset link requested' : 'Unable to request reset link',
      message: accepted
          ? 'If an account exists, check your inbox and spam folder for reset instructions.'
          : AppMessage.friendlyError(error),
      type: accepted ? MessageType.success : MessageType.error,
    );
  }

  // Changes the button text while sending or waiting to resend.
  String buttonLabel(bool loading) {
    if (loading) return 'Sending...';
    if (secondsLeft > 0) return 'Try again in ${secondsLeft}s';
    return 'Send reset link';
  }

  // Return to the email form without losing that email's cooldown.
  void changeEmail() {
    setState(() {
      emailController.text = requestedEmail!;
      requestedEmail = null;
    });
    syncCooldown();
  }

  @override
  Widget build(BuildContext context) {
    // Watch UserViewModel from user_view_model.dart so the UI updates when its data changes.
    final loading = context.watch<UserViewModel>().loading || sending;
    return PopScope(
      canPop: !loading,
      // Reuse AuthPage from auth_layout.dart.
      child: AuthPage(
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Reuse AuthBrand from auth_layout.dart.
              const AuthBrand(),
              const SizedBox(height: 36),
              TextButton.icon(
                onPressed: loading ? null : () => Navigator.maybePop(context),
                icon: const Icon(LucideIcons.arrowLeft, size: 18),
                label: const Text('Back to log in'),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary,
                    padding: EdgeInsets.zero),
              ),
              const SizedBox(height: 48),
              if (requestedEmail != null)
                // Reuse AuthResetConfirmation from auth_reset_confirmation.dart.
                AuthResetConfirmation(
                  email: requestedEmail!,
                  loading: loading,
                  secondsLeft: secondsLeft,
                  onResend: sendResetLink,
                  onChangeEmail: changeEmail,
                )
              else
                Form(
                  key: formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 76, height: 76,
                      decoration: BoxDecoration(color: AppColors.avatar,
                          borderRadius: BorderRadius.circular(22)),
                      child: const Icon(LucideIcons.mail, size: 32, color: AppColors.primary),
                    ),
                    const SizedBox(height: 24),
                    // Reuse AuthTitle from auth_layout.dart.
                    const AuthTitle('Forgot your password?'),
                    const SizedBox(height: 12),
                    const Text('Enter your registered email address to request a password reset link.',
                        style: TextStyle(color: AppColors.secondary, fontSize: 14, height: 1.5)),
                    const SizedBox(height: 28),
                    AbsorbPointer(
                      absorbing: loading,
                      // Reuse EmailField from validated_fields.dart.
                      child: EmailField(
                        controller: emailController,
                        icon: LucideIcons.mail,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => sendResetLink(),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Reuse PrimaryButton from primary_button.dart.
                    PrimaryButton(label: buttonLabel(loading),
                        onPressed: loading || secondsLeft > 0 ? null : sendResetLink),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}