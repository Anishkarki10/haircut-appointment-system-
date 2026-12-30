// Displays email information and the resend countdown.
import 'package:flutter/material.dart';

import '../../constants/auth_constants.dart';
import '../../constants/app_colors.dart';

// The verification and reset messages use the same glass card.
class AuthEmailPanel extends StatelessWidget {
  const AuthEmailPanel({
    super.key,
    required this.child,
    required this.padding,
    required this.radius,
  });

  final Widget child;
  final double padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface, AppColors.selected, AppColors.avatar],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

// The progress bar is the same for verification and password reset.
class AuthCooldownProgress extends StatelessWidget {
  const AuthCooldownProgress({
    super.key,
    required this.seconds,
    this.height = 4,
    this.radius = 8,
    this.background,
  });

  final int seconds;
  final double height;
  final double radius;
  final Color? background; // defaults to AppColors.border

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      // Keep the countdown UI in one place for the email panels.
      child: LinearProgressIndicator(
        value: seconds / AuthConstants.resendSeconds,
        minHeight: height,
        backgroundColor: background ?? AppColors.border,
        color: AppColors.primary,
      ),
    );
  }
}