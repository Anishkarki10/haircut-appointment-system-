// Reuse the email field and send the reset request through the ViewModel.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../constants/shared/app_colors.dart';
import '../../widgets/shared/app_message.dart';
import '../../viewmodel/shared/user_view_model.dart';
import '../../widgets/shared/app_logo.dart';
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
  static const cooldown = Duration(seconds: 60);
  Timer? resendTimer;
  final deadlines = <String, DateTime>{};
  String get emailKey => (requestedEmail ?? emailController.text).trim().toLowerCase();
  int secondsLeft = 0;
  String? requestedEmail;
  bool sending = false;

  @override
  void initState() {
    super.initState();
    emailController.text = widget.initialEmail;
    emailController.addListener(syncCooldown);
  }

  @override
  void dispose() {
    resendTimer?.cancel();
    emailController.removeListener(syncCooldown);
    emailController.dispose();
    super.dispose();
  }

  // Use a deadline so the countdown catches up after the app resumes.
  int remainingSeconds() {
    final milliseconds = deadlines[emailKey]?.difference(DateTime.now()).inMilliseconds ?? 0;
    return (milliseconds / 1000).ceil().clamp(0, cooldown.inSeconds).toInt();
  }

  void syncCooldown() {
    final left = remainingSeconds();
    if (left != secondsLeft) setState(() => secondsLeft = left);
    resendTimer?.cancel();
    if (left == 0) return;
    resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final remaining = remainingSeconds();
      if (remaining != secondsLeft) {
        setState(() => secondsLeft = remaining);
      }
      if (remaining == 0) timer.cancel();
    });
  }

  Future<void> sendResetLink() async {
    final userViewModel = context.read<UserViewModel>();
    if (sending || userViewModel.loading || remainingSeconds() > 0) return;
    // A resend uses the previously submitted address, not an editable field.
    if (requestedEmail == null && !(formKey.currentState?.validate() ?? false)) {
      return;
    }
    final email = requestedEmail ?? emailController.text.trim();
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
        deadlines[email.toLowerCase()] = DateTime.now().add(cooldown);
      }
      if (accepted) requestedEmail = email;
    });
    syncCooldown();
    AppMessage.show(
      context,
      title: accepted ? 'Reset link requested' : 'Unable to request reset link',
      message: accepted
          ? 'If an account exists, check your inbox and spam folder for reset instructions.'
          : AppMessage.friendlyError(error),
      type: accepted ? MessageType.success : MessageType.error,
    );
  }

  String buttonLabel(bool loading) {
    if (loading) return 'Sending...';
    if (secondsLeft > 0) return 'Try again in ${secondsLeft}s';
    return 'Send reset link';
  }

  Widget confirmationPanel(bool loading) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, AppColors.selected, AppColors.avatar],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.avatar,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.mark_email_read_outlined,
                color: AppColors.primary, size: 30),
          ),
          const SizedBox(height: 16),
          const Text('Check your email', style: TextStyle(
            color: AppColors.text, fontSize: 23, fontWeight: FontWeight.w700,
          )),
          const SizedBox(height: 10),
          Text(requestedEmail!, style: const TextStyle(
            color: AppColors.primary, fontSize: 14, fontWeight: FontWeight.w600,
          )),
          const SizedBox(height: 10),
          const Text(
            'If an account exists for this email, you may receive a link to reset '
                'your password. Check your inbox and spam folder.',
            style: TextStyle(color: AppColors.secondary, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 20),
          if (secondsLeft > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: secondsLeft / cooldown.inSeconds,
                color: AppColors.primary,
                backgroundColor: AppColors.avatar,
                minHeight: 4,
              ),
            ),
            const SizedBox(height: 12),
          ],
          PrimaryButton(
            label: loading ? 'Sending...' : secondsLeft > 0
                ? 'Resend in ${secondsLeft}s' : 'Resend reset link',
            onPressed: loading || secondsLeft > 0 ? null : sendResetLink,
          ),
          const SizedBox(height: 8),
          Center(child: TextButton(
            onPressed: loading ? null : () {
              // Returning to the same address restores its countdown.
              setState(() {
                emailController.text = requestedEmail!;
                requestedEmail = null;
              });
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Use a different email'),
          )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<UserViewModel>().loading || sending;
    return PopScope(
      canPop: !loading,
      child: Scaffold(
        backgroundColor: AppColors.background,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const AppLogo(),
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
                confirmationPanel(loading)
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
                    const Text('Forgot your password?', style: TextStyle(
                        color: AppColors.text, fontSize: 34, fontWeight: FontWeight.w700,
                        letterSpacing: -0.8, height: 1.1)),
                    const SizedBox(height: 12),
                    const Text('Enter your registered email address to request a password reset link.',
                        style: TextStyle(color: AppColors.secondary, fontSize: 15, height: 1.5)),
                    const SizedBox(height: 28),
                    AbsorbPointer(
                      absorbing: loading,
                      child: EmailField(
                        controller: emailController,
                        icon: LucideIcons.mail,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => sendResetLink(),
                      ),
                    ),
                    const SizedBox(height: 24),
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