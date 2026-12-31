// US107: Customer Profile > Help & information > Dark mode.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../viewmodel/theme_view_model.dart';
import '../customer/profile/customer_profile_widgets.dart';
import 'app_message.dart';

class AppThemeSwitch extends StatelessWidget {
  const AppThemeSwitch({super.key, this.enabled = true});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeViewModel?>();
    if (theme == null) {
      return const SizedBox.shrink();
    }

    // Wait for the current preference to finish saving before another change.
    final canChange = enabled && !theme.saving;
    final dark = theme.isDarkMode;

    Future<void> changeTheme(bool value) async {
      final success = await theme.setDarkMode(value);
      if (!context.mounted || success) return;

      AppMessage.show(
        context,
        title: 'Unable to change appearance',
        message: 'Please try again.',
        type: MessageType.error,
      );
    }

    // Use the same icon size, text styles and divider as Privacy Policy and About.
    // MergeSemantics lets a screen reader announce the row as one setting.
    return MergeSemantics(
      child: CustomerProfileRow(
        icon: dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
        title: 'Dark mode',
        subtitle: 'Change your app appearance',
        onTap: canChange ? () => changeTheme(!dark) : null,
        // Fit the switch to the text height. The whole row stays tappable.
        trailing: SizedBox(
          width: 44,
          height: 30,
          child: FittedBox(
            child: Switch(
              value: dark,
              activeTrackColor: AppColors.primary,
              activeThumbColor: AppColors.onPrimary,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onChanged: canChange ? changeTheme : null,
            ),
          ),
        ),
      ),
    );
  }
}