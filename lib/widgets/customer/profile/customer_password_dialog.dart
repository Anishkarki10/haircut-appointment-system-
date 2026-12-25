import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../utils/shared/app_validators.dart';

Future<String?> askCurrentPassword(BuildContext context) {
  String password = '';
  final formKey = GlobalKey<FormState>();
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
              foregroundColor: Colors.white),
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
