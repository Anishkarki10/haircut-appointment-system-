// Used by Customer, barber and admin · Welcome.
// Provides the text shown before sign-in.
// Keeps the text and images for the welcome pages in one place.
import 'package:flutter/material.dart';

// Stores the information for each welcome page.
class WalkthroughPageData {
  final String title;
  final String description;
  final IconData icon;

  const WalkthroughPageData({
    required this.title,
    required this.description,
    required this.icon,
  });
}

// US105: Content displayed during the first launch.
class WelcomeWalkthroughContent {
  // The welcome screen reads these pages in order.
  static const pages = [
    WalkthroughPageData(
      title: 'Discover barber shops',
      description: 'Find the right barber near you.',
      icon: Icons.storefront_outlined,
    ),
    WalkthroughPageData(
      title: 'Book your appointment',
      description: 'Choose your service and preferred time.',
      icon: Icons.calendar_month_outlined,
    ),
    WalkthroughPageData(
      title: 'Manage your visits',
      description: 'Keep track of your appointments.',
      icon: Icons.event_available_outlined,
    ),
  ];
}