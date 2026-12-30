import 'package:flutter/material.dart';

import '../../constants/app_palette.dart';
import '../../model/user_model.dart';

enum MessageType { success, error, info }

class AppMessage {
  // Get the admin's rejection reason.
  static String rejectionReasonFrom(String error) {
    const marker = UserModel.rejectionMarker;
    final start = error.indexOf(marker);

    return start < 0
        ? ''
        : error.substring(start + marker.length).trim();
  }

  // Convert Firebase errors into readable messages.
  static String friendlyError(
      String? error, {
        String? fallback,
        bool currentPassword = false,
      }) {
    final code = error ?? '';
    bool has(String value) => code.contains(value);

    if (has('wrong-role-barber')) {
      return 'This is a salon owner account. Select Salon owner to log in.';
    }

    if (has('wrong-role-customer')) {
      return 'This is a customer account. Select Customer to log in.';
    }

    if (has('barber-pending')) {
      return 'Your salon is still being reviewed. You can log in once the admin approves it.';
    }

    if (has('barber-rejected')) {
      final reason = rejectionReasonFrom(code);

      return reason.isEmpty
          ? 'Your salon was not approved. Contact support if you think this is a mistake.'
          : 'Your salon was not approved. Reason: $reason';
    }

    if (has('rejection-reason-required')) {
      return 'Add a reason so the salon owner knows what to fix.';
    }

    if (has('rejection-reason-too-long')) {
      return 'Keep the rejection reason under 300 characters.';
    }

    if (has('not-admin')) {
      return 'This account doesn\'t have admin access.';
    }

    if (has('email-not-verified')) {
      return 'Verify your email before logging in. You can resend the verification email below.';
    }

    if (has('email-already-verified')) {
      return 'Your email is already verified. Log in to continue.';
    }

    if (has('google-email-managed')) {
      return 'Your email is linked to Google and cannot be changed here.';
    }

    if (has('password-provider-required')) {
      return 'This account uses Google Sign-In.';
    }

    // Report the failed step without exposing Firebase account details.
    if (has('google-profile-denied')) {
      return 'Google connected, but profile access was denied. Ask support to check Firestore permissions.';
    }
    if (has('google-services-') || has('google-provider')) {
      return 'Check that Google Play services is installed, enabled and updated.';
    }
    if (has('google-closed')) {
      return 'Google closed the request. If you chose an account, check Google Play services and retry.';
    }
    if (has('google-no-credential')) {
      return 'Android could not provide a Google sign-in. Check Google Play services.';
    }
    if (has('google-interrupted') || has('google-busy')) {
      return 'Keep KapalTime open and try again when the account picker closes.';
    }
    if (has('google-response') || has('google-android')) {
      return 'Android could not finish Google sign-in. Check Google Play services and try again.';
    }
    if (has('google-web-id')) return 'This build is missing its Google client ID.';
    if (has('google-missing-token') ||
        has('clientConfigurationError') ||
        has('providerConfigurationError')) {
      return 'Google Sign-In is not configured correctly. Contact support.';
    }

    if (has('canceled') || has('cancelled')) {
      return 'Google Sign-In was cancelled or could not finish.';
    }

    if (has('user-mismatch')) {
      return 'Please select the Google account linked to this profile.';
    }

    if (has('account-exists-with-different-credential') ||
        has('credential-already-in-use')) {
      return 'Use your existing sign-in method for this email.';
    }

    if (has('photo-too-large')) {
      return 'Please choose a smaller profile photo.';
    }

    if (has('wrong-password') ||
        has('invalid-credential') ||
        has('invalid-login-credentials') ||
        has('INVALID_LOGIN_CREDENTIALS') ||
        has('user-not-found')) {
      return currentPassword
          ? 'Your current password could not be verified. Please try again.'
          : 'Incorrect email or password. Please try again.';
    }

    if (has('email-already-in-use')) {
      return 'This email is already registered. Try logging in instead.';
    }

    if (has('invalid-email')) {
      return 'Enter a valid email address.';
    }

    if (has('weak-password')) {
      return 'Choose a stronger password.';
    }

    if (has('network-request-failed') ||
        has('unavailable') ||
        has('deadline-exceeded')) {
      return 'Could not connect. Check your internet and try again.';
    }

    if (has('too-many-requests')) {
      return 'Too many attempts. Try again later.';
    }

    if (has('user-disabled')) {
      return 'This account is disabled. Contact support.';
    }

    if (has('requires-recent-login') ||
        has('user-token-expired') ||
        has('invalid-user-token')) {
      return 'Please sign in again to continue.';
    }

    if (has('invalid-shop-location')) {
      return 'Place the pin on your salon before saving.';
    }

    if (has('shop-not-published')) {
      return 'Add your salon to the map first.';
    }

    if (has('invalid-shop-address')) {
      return 'Enter your salon address before saving.';
    }

    if (has('permission-denied') ||
        has('operation-not-allowed')) {
      return 'This action is not permitted. Please contact support if it continues.';
    }

    if (has('Registration was incomplete')) {
      return 'Registration was incomplete. Contact support before retrying.';
    }

    if (has('could not be restored')) {
      return 'Account deletion could not be completed. Please contact support.';
    }

    if (has('unable to fetch')) {
      return 'Your account details could not be loaded. Please contact support.';
    }

    return fallback ?? 'Something went wrong. Please try again.';
  }

  // Show a shared message using the current theme.
  static void show(
      BuildContext context, {
        required String title,
        required String message,
        MessageType type = MessageType.info,
      }) {
    final colors = AppPalette.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final isError = type == MessageType.error;
    final color = isError ? colors.danger : colors.primary;

    messenger.clearSnackBars();

    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.surface,
        elevation: 4,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        duration: Duration(seconds: isError ? 6 : 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: color.withValues(alpha: 0.18),
          ),
        ),
        content: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isError
                    ? Icons.error_outline
                    : type == MessageType.success
                    ? Icons.check_circle_outline
                    : Icons.info_outline,
                color: color,
                size: 20,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: colors.secondary,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            IconButton(
              tooltip: 'Dismiss',
              onPressed: messenger.hideCurrentSnackBar,
              icon: Icon(
                Icons.close,
                size: 17,
                color: colors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Display inline errors in light and dark mode.
  static Widget inlineError(String message) {
    return Builder(
      builder: (context) {
        final colors = AppPalette.of(context);

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.danger.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colors.danger.withValues(alpha: 0.18),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.error_outline,
                color: colors.danger,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: colors.danger,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}