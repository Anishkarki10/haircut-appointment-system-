// Displays available booking slots grouped by time of day.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';
import 'package:haircut_appointment_booking_system/constants/shared/service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/shared/booking_slot.dart';
import 'package:haircut_appointment_booking_system/utils/customer/booking/customer_booking_labels.dart';

class CustomerBookingSlotCard extends StatelessWidget {
  const CustomerBookingSlotCard({super.key, required this.slot, required this.active,
    required this.price, required this.onSelected});
  final CustomerBookingSlot slot;
  final bool active;
  final int price;
  final VoidCallback onSelected;

  // Shows how many chairs are available for the slot.
  Widget capacityLabel(CustomerBookingSlot slot) {
    final lastPlace = slot.freeChairs == 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: lastPlace ? const Color(0xFFFFF1DB) : AppColors.avatar,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        lastPlace ? '1 place left' : '${slot.freeChairs} places left',
        style: TextStyle(
          color: lastPlace ? const Color(0xFF9B641F) : AppColors.primary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: active
                  ? const [Color(0xFFF6FAF7), Color(0xFFDCEBE1)]
                  : const [AppColors.surface, AppColors.selected],
            ),
            borderRadius: radius,
            border: Border.all(color: active ? AppColors.primary : AppColors.border),
          ),
          child: Semantics(
            selected: active,
            button: true,
            child: InkWell(
              onTap: onSelected,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : AppColors.avatar,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.access_time_rounded,
                          size: 20, color: active ? Colors.white : AppColors.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${timeLabel(slot.startMinute)} – ${timeLabel(slot.endMinute)}',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                  color: AppColors.text)),
                          const SizedBox(height: 4),
                          Text(slot.chosenBarber != null
                              ? 'with ${slot.chosenBarber!.name} · ${slot.barber.name}'
                              : slot.namedTeam ? 'Any free barber · ${slot.barber.name}'
                              : '${barberLabel(slot.barber)} · ${slot.barber.name}',
                              style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
                          if (slot.totalChairs > 1) ...[
                            const SizedBox(height: 6),
                            capacityLabel(slot),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(formatRupees(price),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    const SizedBox(width: 8),
                    Icon(active ? Icons.check_circle : Icons.radio_button_unchecked,
                        size: 22, color: active ? AppColors.primary : AppColors.secondary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
// Group only real available times, keeping their original order.
String _timeGroup(int minute) {
  if (minute < 12 * 60) return 'Morning';
  if (minute < 17 * 60) return 'Afternoon';
  return 'Evening';
}

// Builds the available time groups and slot cards.
List<Widget> customerBookingSlots({
  required List<CustomerBookingSlot> slots,
  required CustomerBookingSlot? selected,
  required int Function(CustomerBookingSlot) slotPrice,
  required ValueChanged<CustomerBookingSlot> onSelected,
}) {
  final children = <Widget>[];
  String? previousGroup;
  for (final slot in slots) {
    final group = _timeGroup(slot.startMinute);
    if (group != previousGroup) {
      children.add(Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Text(group, style: const TextStyle(
          color: AppColors.secondary, fontSize: 13, fontWeight: FontWeight.w600,
        )),
      ));
      previousGroup = group;
    }
    children.add(CustomerBookingSlotCard(slot: slot, active: selected == slot,
        price: slotPrice(slot), onSelected: () => onSelected(slot)));
  }
  return children;
}
