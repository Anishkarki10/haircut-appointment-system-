import 'package:flutter/material.dart';

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/service_catalog.dart';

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

// Face scan will be added in a future sprint.
class DiscoverFaceScan extends StatelessWidget {
  const DiscoverFaceScan({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.avatar,
      borderRadius: BorderRadius.circular(18),
      child: const ListTile(
        enabled: false,
        leading: Icon(Icons.face_retouching_natural, color: AppColors.primary),
        title: Text('Face Scan', style: TextStyle(
          color: AppColors.primary, fontWeight: FontWeight.w700,
        )),
        trailing: Text('Coming soon', style: TextStyle(color: AppColors.primary)),
      ),
    );
  }
}

// Clearing services leaves the price, rating and favourite filters alone.
class DiscoverServices extends StatelessWidget {
  const DiscoverServices({
    super.key, required this.ids, required this.onOpen, required this.onChanged,
  });

  final List<String> ids;
  final VoidCallback? onOpen;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget shortcut(String label, IconData icon, VoidCallback? onTap) {
      return ActionChip(
        onPressed: onTap,
        avatar: Icon(icon, size: 17, color: AppColors.primary),
        label: Text(label),
        labelStyle: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text,
        ),
        shape: const StadiumBorder(),
        side: const BorderSide(color: AppColors.avatar),
        backgroundColor: AppColors.selected,
        labelPadding: const EdgeInsets.symmetric(horizontal: 5),
      );
    }

    if (ids.isEmpty) {
      return Wrap(
        spacing: 6,
        children: [
          shortcut('All services', Icons.grid_view_rounded, onOpen),
          shortcut('Haircut', Icons.content_cut_rounded, () => onChanged(['haircut'])),
          shortcut('Beard', Icons.face_rounded, () => onChanged(['beard'])),
        ],
      );
    }

    final names = {for (final service in serviceCatalog) service.id: service.name};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              shortcut('Edit services', Icons.tune_rounded, onOpen),
              TextButton(
                onPressed: () => onChanged(const []),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: Text(ids.length == 1 ? 'Clear service' : 'Clear all services'),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final id in ids)
              InputChip(
                label: Text(names[id] ?? id, overflow: TextOverflow.ellipsis),
                labelStyle: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary,
                ),
                backgroundColor: AppColors.avatar,
                shape: const StadiumBorder(),
                side: BorderSide.none,
                deleteIcon: const Icon(Icons.close_rounded, size: 18),
                deleteIconColor: AppColors.primary,
                deleteButtonTooltipMessage: 'Remove ${names[id] ?? id}',
                onDeleted: () => onChanged(ids.where((item) => item != id).toList()),
              ),
          ],
        ),
      ],
    );
  }
}