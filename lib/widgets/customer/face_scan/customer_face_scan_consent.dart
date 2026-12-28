// US17: Ask for consent before opening the front camera.
import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';

// Return false when the customer declines, presses Back or closes the dialog.
Future<bool> askFaceScanConsent(BuildContext context) async {
  return await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      icon: const Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
      title: const Text('Your photo, your choice'),
      content: const Text(
        'Take a photo of your own face to estimate its shape and suggest haircuts. '
        'The scan is processed on your device, not used to identify you.\n\n'
        'Your last photo and result are saved in local app storage until you '
        'replace or delete them. KapalTime does not upload them. '
        'Device backups may retain local data. Delete your scan here before deleting your account.\n\n'
        'You can decline and continue using the app without Face Scan.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Decline'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Accept and continue'),
        ),
      ],
    ),
  ) ?? false;
}
