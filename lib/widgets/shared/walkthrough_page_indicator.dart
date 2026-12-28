// Shows the current welcome page and the total number of pages.
import 'package:flutter/material.dart';

// Shows the current position in the welcome walkthrough.
class WalkthroughPageIndicator extends StatelessWidget {
  final int pageCount;
  final int currentPage;

  const WalkthroughPageIndicator({
    super.key,
    required this.pageCount,
    required this.currentPage,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      label: 'Page ${currentPage + 1} of $pageCount',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(pageCount, (index) {
          // Highlight the dot for the currently visible welcome page.
          final isActive = index == currentPage;

          // Make the selected page indicator wider.
          return AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isActive ? 28 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: isActive
                  ? colors.primary
                  : colors.outlineVariant,
              borderRadius: BorderRadius.circular(8),
            ),
          );
        }),
      ),
    );
  }
}