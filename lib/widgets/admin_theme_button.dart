// Used by Admin · Header.
// US107: switches the whole app between light and dark.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../viewmodel/theme_view_model.dart';
import 'shared/app_message.dart';

class AdminThemeButton extends StatelessWidget {
  const AdminThemeButton({super.key});

  Future<void> toggle(BuildContext context, ThemeViewModel theme) async {
    final saved = await theme.setDarkMode(!theme.isDarkMode);
    if (saved || !context.mounted) return;
    AppMessage.show(context,
        title: 'Unable to change appearance', message: 'Please try again.', type: MessageType.error);
  }

  @override
  Widget build(BuildContext context) {
    // Null in screen tests that don't set up the theme.
    final theme = context.watch<ThemeViewModel?>();
    if (theme == null) return const SizedBox.shrink();
    return IconButton(
      tooltip: theme.isDarkMode ? 'Use light mode' : 'Use dark mode',
      visualDensity: VisualDensity.compact,
      onPressed: theme.saving ? null : () => toggle(context, theme),
      icon: Icon(theme.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          size: 20, color: AdminColors.secondary),
    );
  }
}
