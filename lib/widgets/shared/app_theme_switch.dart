import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/shared/theme_view_model.dart';
import 'app_message.dart';

// US107: Reusable switch for changing the app appearance.
class AppThemeSwitch extends StatelessWidget {
  final bool enabled;

  const AppThemeSwitch({
    super.key,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final themeViewModel = context.watch<ThemeViewModel?>();

    // Allow the widget to be used in isolated screen tests.
    if (themeViewModel == null) {
      return const SizedBox.shrink();
    }

    return SwitchListTile(
      contentPadding: EdgeInsets.zero,

      secondary: Icon(
        themeViewModel.isDarkMode
            ? Icons.dark_mode_outlined
            : Icons.light_mode_outlined,
      ),

      title: const Text('Dark mode'),
      subtitle: const Text('Change your app appearance'),

      value: themeViewModel.isDarkMode,

      // Disable the switch while saving the preference.
      onChanged: !enabled || themeViewModel.saving
          ? null
          : (value) async {
        final success =
        await themeViewModel.setDarkMode(value);

        if (!context.mounted || success) return;

        AppMessage.show(
          context,
          title: 'Unable to change appearance',
          message: 'Please try again.',
          type: MessageType.error,
        );
      },
    );
  }
}