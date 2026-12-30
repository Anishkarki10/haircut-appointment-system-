import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/barber_theme.dart';

// The salon tab bar, styled like the customer one: a floating rounded bar
// with a soft green pill behind the selected tab.
class BarberBottomNav extends StatelessWidget {
  const BarberBottomNav({super.key, required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const tabs = [
    (LucideIcons.calendarDays, 'Today'),
    (LucideIcons.scissors, 'Services'),
    (LucideIcons.clock, 'Hours'),
    (LucideIcons.userRound, 'Profile'),
  ];

  Widget navItem(int index) {
    final selected = currentIndex == index;
    final color = selected ? BarberColors.green : BarberColors.muted;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Semantics(
          button: true,
          selected: selected,
          label: tabs[index].$2,
          child: InkWell(
            onTap: () => onTap(index),
            borderRadius: BorderRadius.circular(13),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
              constraints: const BoxConstraints(minHeight: 48),
              decoration: BoxDecoration(
                color: selected ? BarberColors.green.withValues(alpha: 0.10) : Colors.transparent,
                borderRadius: BorderRadius.circular(13),
              ),
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(tabs[index].$1, size: 20, color: color),
                    const SizedBox(height: 4),
                    Text(
                      tabs[index].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: barberText(11,
                          weight: selected ? FontWeight.w600 : FontWeight.w500, color: color, height: 1.2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 4, 26, 14),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: BarberColors.surface,
                borderRadius: radius,
                border: Border.all(color: BarberColors.line),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 16, offset: const Offset(0, 4)),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Row(children: [for (var i = 0; i < tabs.length; i++) navItem(i)]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
