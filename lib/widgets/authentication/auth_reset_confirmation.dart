// Displays the reset email confirmation and resend action.
import 'package:flutter/material.dart';
import '../../constants/shared/app_colors.dart';
import '../shared/primary_button.dart';
import 'auth_email_panel.dart';
import 'auth_layout.dart';

class AuthResetConfirmation extends StatelessWidget {
  const AuthResetConfirmation({
    super.key,
    required this.email,
    required this.loading,
    required this.secondsLeft,
    required this.onResend,
    required this.onChangeEmail,
  });

  final String email;
  final bool loading;
  final int secondsLeft;
  final VoidCallback onResend;
  final VoidCallback onChangeEmail;
  @override
  Widget build(BuildContext context) {
    // Reuse AuthEmailPanel from auth_email_panel.dart.
    return AuthEmailPanel(
      padding: 20,
      radius: 24,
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
          // Reuse AuthTitle from auth_layout.dart.
          const AuthTitle('Check your email'),
          const SizedBox(height: 10),
          Text(email, style: const TextStyle(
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
            // Reuse AuthCooldownProgress from auth_email_panel.dart.
            AuthCooldownProgress(seconds: secondsLeft, radius: 6, background: AppColors.avatar),
            const SizedBox(height: 12),
          ],
          // Reuse PrimaryButton from primary_button.dart.
          PrimaryButton(
            label: loading ? 'Sending...' : secondsLeft > 0
                ? 'Resend in ${secondsLeft}s' : 'Resend reset link',
            onPressed: loading || secondsLeft > 0 ? null : onResend,
          ),
          const SizedBox(height: 8),
          Center(child: TextButton(
            onPressed: loading ? null : onChangeEmail,
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Use a different email'),
          )),
        ],
      ),
    );
  }

}