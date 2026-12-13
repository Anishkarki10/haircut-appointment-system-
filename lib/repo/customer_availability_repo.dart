import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/barber_schedule_model.dart';
import '../model/customer_booking_slot.dart';
import '../widgets/shop_model.dart';

// Customers read only public schedules and occupied blocks, not other bookings.
class CustomerAvailabilityRepo {
  CustomerAvailabilityRepo({FirebaseFirestore? firestore})
      : db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore db;

  DocumentReference<Map<String, dynamic>> dayRef(String barberId, DateTime date) =>
      db.collection('bookingDays').doc(barberId).collection('dates')
          .doc(BarberScheduleModel.dateKey(date));

  Set<int> readOccupied(Map<String, dynamic>? data) {
    if (data == null) return {};
    final blocks = data['occupied'];
    if (blocks is! List || blocks.any((b) => b is! int || b < 0 || b >= 48) ||
        blocks.toSet().length != blocks.length) {
      throw StateError('Invalid booking availability data');
    }
    return blocks.cast<int>().toSet();
  }

  BarberScheduleModel? readSchedule(String id, Map<String, dynamic>? data) {
    // Never guess opening hours if a barber has not saved their schedule.
    if (data == null || data['barberId'] != id || data['weeklyHours'] is! Map ||
        data['breaks'] is! List || data['daysOff'] is! List) return null;
    return BarberScheduleModel.fromMap(id, data);
  }

  Future<List<CustomerBookingSlot>> getSlots({required List<ShopModel> barbers,
    required List<String> serviceIds, required int serviceMinutes,
    required DateTime date}) async {
    const server = GetOptions(source: Source.server);
    final slots = <CustomerBookingSlot>[];
    // Read fresh data for each eligible barber, not the old selection snapshot.
    for (final barber in barbers) {
      final shopDoc = await db.collection('shops').doc(barber.placeId).get(server);
      final data = shopDoc.data();
      if (data == null) continue;
      final shop = ShopModel.fromFirestore(shopDoc.id, data);
      if (!shop.acceptingClients || !serviceIds.every(shop.services.contains)) continue;
      final scheduleDoc = await db.collection('schedules').doc(shop.placeId).get(server);
      final schedule = readSchedule(shop.placeId, scheduleDoc.data());
      if (schedule == null) continue;
      final day = await dayRef(shop.placeId, date).get(server);
      slots.addAll(availableBookingSlots(barber: shop, schedule: schedule,
          date: date, serviceMinutes: serviceMinutes, occupied: readOccupied(day.data())));
    }
    slots.sort((a, b) {
      final time = a.startMinute.compareTo(b.startMinute);
      return time != 0 ? time : a.barber.name.compareTo(b.barber.name);
    });
    return slots;
  }
}