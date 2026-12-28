// Provides the verification messages and resend actions for Login and Register.
import 'package:flutter/material.dart';
import '../../constants/shared/app_colors.dart';
import '../../utils/shared/app_validators.dart';
import '../shared/primary_button.dart';
import 'auth_email_panel.dart';
import '../shared/custom_text_field.dart';
import '../shared/app_message.dart';

// Login has a compact reminder; registration has the full saved-account panel.
class AuthLoginVerificationPanel extends StatelessWidget {
  const AuthLoginVerificationPanel({
    super.key,
    required this.loading,
    required this.resending,
    required this.seconds,
    required this.onResend,
  });

  final bool loading;
  final bool resending;
  final int seconds;
  final VoidCallback onResend;
  @override
  Widget build(BuildContext context) {
    final disabled = loading || resending || seconds > 0;
    String buttonLabel = 'Resend verification email';
    if (seconds > 0) buttonLabel = 'Resend in ${seconds}s';
    if (resending) buttonLabel = 'Sending verification email...';

    // Reuse AuthEmailPanel from auth_email_panel.dart.
    return AuthEmailPanel(
      padding: 12,
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.mark_email_unread_outlined,
                  color: AppColors.primary, size: 22),
              SizedBox(width: 10),
              Expanded(child: Text('Verify your email',
                  style: TextStyle(color: AppColors.text,
                      fontWeight: FontWeight.w600))),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Check your inbox and spam folder before logging in.',
              style: TextStyle(color: AppColors.secondary, fontSize: 13)),
          const SizedBox(height: 8),
          if (seconds > 0) ...[
            // Reuse AuthCooldownProgress from auth_email_panel.dart.
            AuthCooldownProgress(seconds: seconds, height: 3),
            const SizedBox(height: 4),
          ],
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: disabled ? null : onResend,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                disabledForegroundColor: AppColors.secondary,
              ),
              child: Text(buttonLabel, textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );
  }

}

class AuthRegisterVerificationPanel extends StatelessWidget {
  const AuthRegisterVerificationPanel({
    super.key,
    required this.email,
    required this.loading,
    required this.isBarber,
    required this.needsSignOut,
    required this.alreadyVerified,
    required this.verificationSent,
    required this.verificationError,
    required this.seconds,
    required this.resendPasswordController,
    required this.onFinish,
    required this.onResend,
    required this.onLogin,
  });

  final String email;
  final bool loading;
  final bool isBarber;
  final bool needsSignOut;
  final bool alreadyVerified;
  final bool verificationSent;
  final String? verificationError;
  final int seconds;
  final TextEditingController resendPasswordController;
  final VoidCallback onFinish;
  final VoidCallback onResend;
  final VoidCallback onLogin;
  @override
  Widget build(BuildContext context) {
    final color = alreadyVerified || verificationError == null
        ? AppColors.primary : AppColors.danger;
    return AuthEmailPanel(
      padding: 18,
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(alreadyVerified ? Icons.check_circle_outline :
              Icons.mark_email_unread_outlined, color: color, size: 30),
            ),
          ),
          const SizedBox(height: 14),
          Text(needsSignOut ? 'Finish registration' : alreadyVerified
              ? 'Email verified!' : 'Verify your email',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                  color: AppColors.text)),
          const SizedBox(height: 8),
          Text(email,
              style: const TextStyle(color: AppColors.primary,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(needsSignOut ? 'Your account is saved. Finish signing out first.' :
          alreadyVerified ? 'Your email is already verified. Log in to continue.' :
          verificationSent ? 'Your account is saved. Check your inbox or spam folder for the verification link.' :
          'Your account is saved, but the verification email could not be sent. You can retry below.',
              style: const TextStyle(color: AppColors.secondary, height: 1.5)),
          if (isBarber) ...[
            const SizedBox(height: 8),
            const Text('The admin must also approve your salon before you can log in.',
                style: TextStyle(color: AppColors.secondary, fontSize: 12)),
          ],
          if (verificationError != null && !alreadyVerified) ...[
            const SizedBox(height: 12),
            // Use the shared AppMessage helper from app_message.dart.
            AppMessage.inlineError(verificationError!),
          ],
          const SizedBox(height: 16),
          if (needsSignOut)
            // Reuse PrimaryButton from primary_button.dart.
            PrimaryButton(label: loading ? 'Finishing...' : 'Finish registration',
                onPressed: loading ? null : onFinish)
          else ...[
            if (!alreadyVerified) ...[
              if (seconds > 0) ...[
                AuthCooldownProgress(seconds: seconds),
                const SizedBox(height: 12),
              ] else if (!loading) ...[
                const Text('Re-enter your password to request another email.',
                    style: TextStyle(color: AppColors.secondary, fontSize: 12)),
                const SizedBox(height: 10),
                // Reuse PasswordField from custom_text_field.dart.
                PasswordField(key: const ValueKey('resendPassword'),
                    controller: resendPasswordController,
                    validator: AppValidators.password,
                    onSubmitted: (_) => onResend()),
                const SizedBox(height: 12),
              ],
              PrimaryButton(
                label: loading ? 'Please wait...' : seconds > 0
                    ? 'Resend in ${seconds}s' : 'Resend verification email',
                icon: Icons.mail_outline,
                onPressed: loading || seconds > 0 ? null : onResend,
              ),
              const SizedBox(height: 8),
            ],
            TextButton(onPressed: loading ? null : onLogin,
                child: const Text('Go to login',
                    style: TextStyle(color: AppColors.primary,
                        fontWeight: FontWeight.bold))),
          ],
        ],
      ),
    );
  }

}