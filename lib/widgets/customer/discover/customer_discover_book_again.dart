// Shows the next appointment and shops from completed bookings.
import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/appointment.dart';
import '../../../model/shared/shop_model.dart';
import '../../../repo/customer/customer_appointments_repo.dart';
import '../../../screens/customer/booking/customer_appointment_details_screen.dart';
import '../../../screens/customer/booking/customer_booking_screen.dart';
import '../../../widgets/shared/shop_photo.dart';

class CustomerDiscoverBookAgain extends StatelessWidget {
  const CustomerDiscoverBookAgain({
    super.key,
    required this.history,
    required this.shops,
  });

  final CustomerAppointmentsResult? history;
  final List<ShopModel> shops;

  @override
  Widget build(BuildContext context) {
    // Wait for fresh appointments before offering a rebooking.
    final data = history;
    if (data == null || data.isCached) return const SizedBox.shrink();

    final byId = {for (final shop in shops) shop.placeId: shop};
    final now = DateTime.now();
    final past = appointmentsForTab(data.appointments, past: true, now: now)
        .where((b) => b.canRepeat && byId[b.barberId]?.acceptingClients == true);
    final upcoming = appointmentsForTab(data.appointments, past: false, now: now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (upcoming.isNotEmpty)
          visitCard(
            label: 'Next visit',
            visit: upcoming.first,
            shop: byId[upcoming.first.barberId],
            detail: '${upcoming.first.dateLabel} · ${upcoming.first.timeLabel}',
            actionIcon: Icons.chevron_right_rounded,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                // Reuse CustomerAppointmentDetailsScreen from customer_appointment_details_screen.dart.
                builder: (_) => CustomerAppointmentDetailsScreen(
                  appointment: upcoming.first,
                ),
              ),
            ),
          ),
        if (past.isNotEmpty)
          visitCard(
            label: 'Book again',
            visit: past.first,
            shop: byId[past.first.barberId],
            detail: past.first.serviceLabel,
            actionIcon: Icons.replay_rounded,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                // Reuse CustomerBookingScreen from customer_booking_screen.dart.
                builder: (_) => CustomerBookingScreen(
                  previousBarberId: past.first.barberId,
                  previousServiceIds: past.first.serviceIds,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // Next visit and Book again use the same card design.
  Widget visitCard({
    required String label,
    required CustomerAppointment visit,
    required ShopModel? shop,
    required String detail,
    required IconData actionIcon,
    required VoidCallback onTap,
  }) {
    final name = visit.shopName.isNotEmpty
        ? visit.shopName
        : shop?.name ?? visit.barberName;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 54,
                    child: shop != null
                        ? ShopPhoto(shop: shop)
                        : const ColoredBox(
                      color: AppColors.selected,
                      child: Icon(
                        Icons.event_available_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        name.isEmpty ? 'Barbershop' : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppColors.selected,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    actionIcon,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
