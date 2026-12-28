// Displays one welcome page using the content passed by the walkthrough screen.
import 'package:flutter/material.dart';

import '../../constants/shared/welcome_walkthrough_content.dart';

// Reusable layout for each welcome walkthrough page.
class WelcomeWalkthroughPage extends StatelessWidget {
  final WalkthroughPageData data;

  const WelcomeWalkthroughPage({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // Use the available space to size the welcome content.
    return LayoutBuilder(
      builder: (context, constraints) {
        // Allow scrolling on smaller screens.
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Display the icon for the current page.
                    Container(
                      width: 132,
                      height: 132,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        data.icon,
                        size: 60,
                        color: colors.onPrimaryContainer,
                      ),
                    ),

                    const SizedBox(height: 32),

                    Text(
                      data.title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      data.description,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}