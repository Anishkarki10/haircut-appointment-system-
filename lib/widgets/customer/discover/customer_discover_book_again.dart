import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/appointment.dart';
import '../../../model/shared/shop_model.dart';
import '../../../repo/customer/customer_appointments_repo.dart';
import '../../../screens/customer/customer_appointment_details_screen.dart';
import '../../../screens/customer/customer_booking_screen.dart';
import '../../../widgets/shared/shop_photo.dart';

class CustomerDiscoverBookAgain extends StatelessWidget {
  const CustomerDiscoverBookAgain({super.key, required this.history, required this.shops});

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
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (upcoming.isNotEmpty)
        Card(
          elevation: 0, margin: const EdgeInsets.only(top: 4, bottom: 2),
          color: AppColors.selected,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.avatar)),
          child: ListTile(
            dense: true, visualDensity: VisualDensity.compact,
            minLeadingWidth: 20, horizontalTitleGap: 10,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            leading: const Icon(Icons.event_available, size: 19, color: AppColors.primary),
            title: Text('Next visit · ${upcoming.first.shopName}',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                    color: AppColors.primary)),
            subtitle: Text('${upcoming.first.dateLabel} · ${upcoming.first.timeLabel}',
                style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
            trailing: const Icon(Icons.chevron_right, size: 18, color: AppColors.primary),
            onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => CustomerAppointmentDetailsScreen(appointment: upcoming.first))),
          ),
        ),
      if (past.isNotEmpty) bookAgainRow(context, past.first, byId[past.first.barberId]!),
    ]);
  }

  Widget bookAgainRow(BuildContext context, CustomerAppointment visit, ShopModel shop) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: const Color(0xFFE3F7EE),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.avatar),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => CustomerBookingScreen(
              previousBarberId: visit.barberId,
              previousServiceIds: visit.serviceIds,
            ),
          )),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(children: [
              ClipOval(child: SizedBox.square(dimension: 40, child: ShopPhoto(shop: shop))),
              const SizedBox(width: 10),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Book again', style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary,
                  )),
                  const SizedBox(height: 2),
                  Text('${visit.shopName} · ${visit.serviceLabel}',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
                ],
              )),
              const SizedBox(width: 6),
              const DecoratedBox(
                decoration: ShapeDecoration(color: AppColors.primary, shape: StadiumBorder()),
                child: Padding(padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text('Rebook', style: TextStyle(color: Colors.white,
                        fontWeight: FontWeight.w600, fontSize: 12))),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}