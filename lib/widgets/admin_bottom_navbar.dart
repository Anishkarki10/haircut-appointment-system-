import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';

class AdminBottomNavbar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  // Salons waiting for review, shown on the Approvals tab.
  final int pendingCount;

  const AdminBottomNavbar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.pendingCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: AdminColors.border,
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onTap,
        type: BottomNavigationBarType.fixed,
        backgroundColor: AdminColors.background,
        selectedItemColor: AdminColors.primary,
        unselectedItemColor: AdminColors.secondary,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
        ),
        iconSize: 24,
        elevation: 0,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Overview',
          ),

          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: pendingCount > 0,
              backgroundColor: AdminColors.danger, textColor: AdminColors.onDanger,
              label: Text(pendingCount > 99 ? '99+' : '$pendingCount'),
              child: const Icon(Icons.people_outline),
            ),
            label: 'Approvals',
          ),

          const BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Bookings',
          ),
        ],
      ),
    );
  }
}