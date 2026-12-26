// "See what customers see": the salon's menu drawn like the customer's salon
// page (customer colours), from the profile the owner is editing.
import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../constants/shared/app_colors.dart';
import '../constants/shared/service_catalog.dart';
import '../model/shared/shop_model.dart';
import '../model/shared/user_model.dart';

class BarberMenuPreviewSheet extends StatelessWidget {
  const BarberMenuPreviewSheet({super.key, required this.salon, this.note});

  final UserModel salon;
  // Why customers can't see this menu yet, if they can't (not on the map...).
  final String? note;

  // The listing customers would get, built the same way the sync builds it.
  ShopModel get _shop => ShopModel(
        placeId: salon.id,
        name: salon.shopName.isEmpty ? 'Your salon' : salon.shopName,
        address: salon.address,
        latitude: 0,
        longitude: 0,
        services: salon.services,
        prices: salon.prices,
        durations: salon.durations,
        ownServices: [
          for (final s in salon.ownServices)
            if (salon.services.contains(s.id)) s,
        ],
        acceptingClients: salon.acceptingClients,
      );

  @override
  Widget build(BuildContext context) {
    final shop = _shop;
    final services = shop.offeredServices;
    final ownCount = services.where((s) => isOwnService(s.id)).length;

    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(22)),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 10, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(color: BarberColors.line, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('CUSTOMER VIEW',
                                  style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
                              const SizedBox(height: 3),
                              Text('How customers see your menu.',
                                  style: barberText(12.5, color: BarberColors.muted, height: 1.4)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          icon: const Icon(Icons.close, color: BarberColors.muted),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: BarberColors.cream, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 18, color: BarberColors.amber),
                        const SizedBox(width: 10),
                        Expanded(child: Text(note!, style: barberText(12.5, height: 1.35))),
                      ],
                    ),
                  ),
                ),
              // From here down it's drawn the way the customer's salon page draws it.
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(shop.name,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: AppColors.text)),
                    const SizedBox(height: 4),
                    Text(shop.priceLabel,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Services',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text)),
                        ),
                        Text('${services.length} offered',
                            style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
                      ],
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: services.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          child: Text('This shop has not published any services yet.',
                              style: TextStyle(fontSize: 13, color: AppColors.secondary)),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          itemCount: services.length,
                          separatorBuilder: (_, _) => const Divider(color: AppColors.border, height: 1),
                          itemBuilder: (_, i) => _row(shop, services[i]),
                        ),
                ),
              ),
              if (ownCount > maxOwnServicesPerBooking)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                  child: Text(
                    'Customers can pick up to $maxOwnServicesPerBooking of your own services in one booking.',
                    style: barberText(12, color: BarberColors.muted),
                  ),
                )
              else
                const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // Same layout as a service row on the customer's salon page.
  Widget _row(ShopModel shop, CatalogService service) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: AppColors.selected, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.content_cut_rounded, color: AppColors.primary, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(service.name,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
                const SizedBox(height: 4),
                Text('${shop.minutesOf(service)} min', style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(formatRupees(shop.priceOf(service)),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ],
      ),
    );
  }
}
