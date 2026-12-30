// Asks for the current password before sensitive account changes.
import 'package:flutter/material.dart';

import '../../../constants/app_colors.dart';
import '../../../utils/shared/app_validators.dart';

// Displays a password confirmation dialog and returns the entered password.
Future<String?> askCurrentPassword(BuildContext context) {
  String password = '';
  final formKey = GlobalKey<FormState>();
  // Open the dialog and return the selected result.
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Confirm your password'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter your current password to change your email address.'),
            const SizedBox(height: 16),
            TextFormField(
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.visiblePassword,
              onChanged: (value) => password = value,
              validator: AppValidators.currentPassword,
              decoration: InputDecoration(
                labelText: 'Current password',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary),
          onPressed: () {
            if (formKey.currentState?.validate() ?? false) {
              Navigator.pop(dialogContext, password);
            }
          },
          child: const Text('Confirm'),
        ),
      ],
    ),
  );
}
