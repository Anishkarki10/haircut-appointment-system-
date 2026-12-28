// Displays travel options for reaching the selected shop.
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';

// A small sheet shared by directions from both the map and list.
class CustomerMapDirectionsSheet extends StatelessWidget {
  const CustomerMapDirectionsSheet({
    super.key,
    required this.shop,
    required this.isDemo,
    this.distanceLabel,
    this.hasOrigin = false,
  });

  final ShopModel shop;
  final bool isDemo;
  final String? distanceLabel;
  final bool hasOrigin;

  // Return the chosen travel mode to the map screen.
  Widget travelOption(BuildContext context, IconData icon, String title,
      String mode) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      tileColor: AppColors.surface,
      leading: CircleAvatar(
        backgroundColor: AppColors.avatar,
        child: Icon(icon, color: AppColors.primary),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.arrow_outward_rounded,
          size: 18, color: AppColors.primary),
      onTap: () => Navigator.pop(context, mode),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Match the rounded, glass-style search sheet and allow short screens
    // to scroll instead of cutting off the options.
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: AppColors.background.withValues(alpha: 0.95),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Get directions', style: TextStyle(
                          color: AppColors.text,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        )),
                      ),
                      IconButton(
                        tooltip: 'Close directions',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  // Show the destination before sending the customer to Maps.
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.location_on_outlined,
                        color: AppColors.primary),
                    title: Text(shop.name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(shop.address.trim().isEmpty
                        ? 'Saved shop location'
                        : shop.address),
                  ),
                  // Show the starting point and honest distance before navigation.
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.my_location_rounded, color: Color(0xFF4285F4)),
                    title: Text(hasOrigin ? 'From your current location' : 'Choose a starting point in Maps'),
                    subtitle: distanceLabel == null ? null
                        : Text('$distanceLabel · straight line'),
                  ),
                  // Make it clear when the selected location is only a sample shop.
                  if (isDemo)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text('Sample location only — not a verified barber shop.',
                          style: TextStyle(color: AppColors.secondary)),
                    ),
                  const SizedBox(height: 8),
                  travelOption(context, Icons.directions_car_outlined,
                      'Driving', 'driving'),
                  const SizedBox(height: 8),
                  travelOption(context, Icons.directions_walk_rounded,
                      'Walking', 'walking'),
                  const SizedBox(height: 14),
                  const Text(
                    'Google Maps opens the actual route, road distance and estimated travel time.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.secondary, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}