// Shares headings, small icon buttons and the map button used by Discover.
import 'package:flutter/material.dart';
import '../../../constants/shared/app_colors.dart';

// Nearby, Recommended and Recently viewed use the same heading.
class DiscoverHeading extends StatelessWidget {
  const DiscoverHeading(this.title, {super.key, this.icon, this.action});

  final String title;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      if (icon != null) ...[
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 7),
      ],
      Expanded(child: Text(title, style: const TextStyle(
        fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.text,
      ))),
      ?action,
    ]);
  }
}

// Favourites, notifications and filters share this button.
class DiscoverIconButton extends StatelessWidget {
  const DiscoverIconButton(this.icon, this.onTap, {
    super.key, required this.tooltip, this.showBadge = false, this.count = 0,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final bool showBadge;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: showBadge || count > 0,
      backgroundColor: count > 0 ? AppColors.primary : AppColors.danger,
      label: count > 0 ? Text('$count') : null,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, size: 21),
        style: IconButton.styleFrom(
          minimumSize: const Size.square(48),
          foregroundColor: count > 0 ? AppColors.primary : AppColors.text,
          backgroundColor: count > 0 ? AppColors.selected : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: count > 0 ? AppColors.primary : AppColors.border),
          ),
        ),
      ),
    );
  }
}

// Keep the map shortcut separate from the rest of the Discover layout.
class CustomerDiscoverMapButton extends StatelessWidget {
  const CustomerDiscoverMapButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.map_outlined, size: 18),
        label: const Text('Explore shops on the map'),
      ),
    );
  }
}
