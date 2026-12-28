// Displays the network problem and retry action used on customer screens.
import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../shared/primary_button.dart';

// Reusable connection error and retry card for customer screens.
class CustomerConnectionCard extends StatelessWidget {
  const CustomerConnectionCard({
    super.key,
    required this.onRetry,
    this.retrying = false,
    this.title = 'Connection unavailable',
    this.message = 'Check your internet connection and try again.',
  });

  final VoidCallback onRetry;
  final bool retrying;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.selected,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.secondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          // Reuse PrimaryButton from primary_button.dart.
          PrimaryButton(
            label: retrying ? 'Connecting...' : 'Try again',
            icon: retrying ? null : Icons.refresh_rounded,
            onPressed: retrying ? null : onRetry,
          ),
          // Replace the retry action with loading feedback while reconnecting.
          if (retrying) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(color: AppColors.primary),
          ],
        ],
      ),
    );
  }
}
