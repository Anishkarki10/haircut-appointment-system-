import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';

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