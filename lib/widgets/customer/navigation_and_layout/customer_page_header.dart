// Provides the page heading, back button and layout used by customer screens.
import 'package:flutter/material.dart';
import '../../../constants/shared/app_colors.dart';

// The same clean heading is used on customer pages.
class CustomerPageHeader extends StatelessWidget {
  const CustomerPageHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.showBack = false,
    this.onBack,
    this.backTooltip = 'Back',
    this.backIcon = Icons.arrow_back_rounded,
    this.action,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final bool showBack;
  final VoidCallback? onBack;
  final String backTooltip;
  final IconData backIcon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Add the back button only on pages that need it.
        if (showBack) ...[
          CustomerHeaderButton(
            icon: backIcon,
            tooltip: backTooltip,
            onPressed: onBack,
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                    letterSpacing: -0.6,
                    height: 1.15,
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.secondary,
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ),
        ),
        // Allow each screen to supply an optional action on the right.
        if (action != null) ...[
          const SizedBox(width: 8),
          action!,
        ],
      ],
    );
  }
}

// Back and refresh use the same rounded button.
class CustomerHeaderButton extends StatelessWidget {
  const CustomerHeaderButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 21),
      style: IconButton.styleFrom(
        minimumSize: const Size.square(48),
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}

// Standalone pages keep a header above their own scrollable content.
class CustomerPageBody extends StatelessWidget {
  const CustomerPageBody({
    super.key,
    required this.header,
    required this.child,
  });

  final CustomerPageHeader header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.selected, AppColors.background, AppColors.background],
          stops: [0, 0.48, 1],
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Column(
              children: [
                // Let the header scroll on very short screens or with large text.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight * 0.45,
                  ),
                  child: SingleChildScrollView(
                    primary: false,
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                    child: header,
                  ),
                ),
                Expanded(child: child),
              ],
            );
          },
        ),
      ),
    );
  }
}