// Provides the location button, map tile error and map attribution controls.
import 'package:flutter/material.dart';

import '../../../constants/customer/map/customer_map_constants.dart';
import '../../../constants/shared/app_colors.dart';

// Refresh GPS and move to the device location.
class CustomerMapLocationButton extends StatelessWidget {
  const CustomerMapLocationButton({
    super.key,
    required this.locating,
    required this.hasLocation,
    required this.onLocate,
  });

  final bool locating;
  final bool hasLocation;
  final VoidCallback onLocate;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        tooltip: 'My location',
        onPressed: locating ? null : onLocate,
        icon: locating
            ? const SizedBox(width: 20, height: 20,
            child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(hasLocation ? Icons.my_location_rounded : Icons.location_searching_rounded,
            color: AppColors.primary),
      ),
    );
  }
}

// Give the customer a retry button if the map cannot load.
class CustomerMapTileError extends StatelessWidget {
  const CustomerMapTileError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(children: [
          const Expanded(child: Text('Map tiles could not load', style: TextStyle(fontSize: 12))),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ]),
      ),
    );
  }
}

// Keep the map credits visible below the controls.
class CustomerMapCredits extends StatelessWidget {
  const CustomerMapCredits({
    super.key,
    required this.isDemo,
    required this.onTap,
  });

  final bool isDemo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      children: [
        if (isDemo)
          const ColoredBox(color: AppColors.surface,
            child: Padding(padding: EdgeInsets.all(3),
                child: Text('Sample shops', style: TextStyle(fontSize: 10))),
          ),
        Material(
          color: AppColors.surface,
          child: InkWell(
            onTap: onTap,
            child: const Padding(padding: EdgeInsets.all(3),
                child: Text(CustomerMapConstants.creditsLabel, style: TextStyle(fontSize: 10))),
          ),
        ),
      ],
    );
  }
}