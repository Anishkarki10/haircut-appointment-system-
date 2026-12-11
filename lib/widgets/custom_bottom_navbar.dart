// Keep the same glass navigation bar on every customer tab.
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';

class CustomBottomNav extends StatelessWidget {
  const CustomBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  // Navigation Item
  Widget navItem({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final isSelected = currentIndex == index;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: InkWell(
            onTap: () => onTap(index),
            borderRadius: BorderRadius.circular(16),
            splashColor:
            AppColors.primary.withValues(alpha: 0.05),
            highlightColor: Colors.transparent,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                width: 42,
                height: 34,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.10)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.text.withValues(alpha: 0.80),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Floating Glass Navbar
  @override
  Widget build(BuildContext context) {
    final backgroundColor =
        Scaffold.maybeOf(context)?.widget.backgroundColor ??
            Theme.of(context).scaffoldBackgroundColor;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          26, 0, 26, 14,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 340,
            ),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.07),
                    blurRadius: 16,
                    spreadRadius: 0,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 20,
                    sigmaY: 20,
                  ),
                  child: Material(
                    color: backgroundColor.withValues(
                      alpha: 0.86,
                    ),
                    child: Row(
                      children: [
                        navItem(
                          index: 0,
                          label: 'Discover',
                          icon: LucideIcons.compass,
                        ),
                        navItem(
                          index: 1,
                          label: 'Map',
                          icon: LucideIcons.map,
                        ),
                        navItem(
                          index: 2,
                          label: 'Bookings',
                          icon: LucideIcons.calendarDays,
                        ),
                        navItem(
                          index: 3,
                          label: 'Profile',
                          icon: LucideIcons.userRound,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}