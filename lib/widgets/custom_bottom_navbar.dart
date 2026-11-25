import 'package:flutter/material.dart';

// Bottom navigation shared by all four tabs
class CustomBottomNav extends StatelessWidget {
  int currentIndex;
  Function(int) onTap; // the screen decides what happens when a tab is tapped

  CustomBottomNav({super.key, required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      currentIndex: currentIndex,
      onTap: onTap,
      selectedItemColor: Colors.teal,
      unselectedItemColor: Colors.grey,
      items: [
        BottomNavigationBarItem(
          icon: Icon(Icons.explore_outlined),
          label: "Discover",
        ),
        BottomNavigationBarItem(icon: Icon(Icons.map_outlined), label: "Map"),
        BottomNavigationBarItem(
          icon: Icon(Icons.calendar_today_outlined),
          label: "Bookings",
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: "Profile",
        ),
      ],
    );
  }
}
