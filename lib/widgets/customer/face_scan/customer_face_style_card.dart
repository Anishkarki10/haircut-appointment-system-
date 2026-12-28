// US20, US21, US54: Reuse one hairstyle card in the results and My Styles.
import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/customer/face_scan/customer_haircut_style.dart';

class CustomerFaceStyleCard extends StatelessWidget {
  const CustomerFaceStyleCard({
    super.key,
    required this.style,
    required this.saved,
    required this.onSave,
    required this.onFindShops,
  });

  final CustomerHaircutStyle style;
  final bool saved;
  final VoidCallback? onSave;
  final VoidCallback onFindShops;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Load the example from assets instead of requesting an online image.
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 1.35,
                child: Image.asset(style.imageAsset, fit: BoxFit.cover, alignment: Alignment.topCenter),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: IconButton.filled(
                  tooltip: saved ? 'Remove from My Styles' : 'Save to My Styles',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: saved ? AppColors.danger : AppColors.primary,
                  ),
                  onPressed: onSave,
                  icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(style.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                Text(style.reason, style: const TextStyle(color: AppColors.secondary, height: 1.4)),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onFindShops,
                    icon: const Icon(Icons.location_on_outlined),
                    label: const Text('Find nearby shops'),
                    style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
