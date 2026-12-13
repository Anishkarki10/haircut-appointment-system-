import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/barber_schedule_model.dart';
import '../model/customer_booking_slot.dart';
import '../widgets/shop_model.dart';

// Customers read only public schedules and occupied blocks, not other bookings.
class CustomerAvailabilityRepo {
  CustomerAvailabilityRepo({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : db = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore db;
  final FirebaseAuth auth;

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

  // Re-read every dependency inside the transaction. US24 calls this only when
  // the customer confirms, after the candidate write rules are reviewed and deployed.
  // Selecting or reviewing a slot never writes anything.
  // Both the private appointment and public occupied blocks commit together.
  Future<String> reserve(CustomerSlotDraft draft, {String notes = ''}) async {
    final user = auth.currentUser;
    if (user == null || !user.emailVerified) throw StateError('Sign in again');
    if (!draft.valid || notes.trim().length > 500) throw StateError('Invalid booking');
    final slot = draft.slot;
    final barberId = slot.barber.placeId;
    final booking = db.collection('bookings').doc();
    final day = dayRef(barberId, slot.date);
    await db.runTransaction((tx) async {
      final profile = (await tx.get(db.collection('users').doc(user.uid))).data();
      final shopData = (await tx.get(db.collection('shops').doc(barberId))).data();
      final schedule = readSchedule(barberId,
          (await tx.get(db.collection('schedules').doc(barberId))).data());
      final occupied = readOccupied((await tx.get(day)).data());
      if (profile == null || (profile['role'] ?? 'customer') != 'customer' || shopData == null || schedule == null) {
        throw StateError('Booking is no longer available');
      }
      final shop = ShopModel.fromFirestore(barberId, shopData);
      if (!draft.serviceIds.every(shop.services.contains)) throw StateError('Services changed');
      final available = availableBookingSlots(barber: shop, schedule: schedule,
          date: slot.date, serviceMinutes: draft.minutes, occupied: occupied);
      if (!available.any((s) => s.startMinute == slot.startMinute)) {
        throw StateError('This slot is no longer available. Choose another time.');
      }
      // No reads after this point. Firestore retries if the day changes.
      occupied.addAll(slot.blocks);
      tx.set(day, {'occupied': occupied.toList()..sort(), 'lastBookingId': booking.id});
      tx.set(booking, {
        'customerId': user.uid,
        'customerName': profile['name'],
        'customerPhone': profile['contact'],
        'barberId': barberId,
        'barberName': shopData['barberName'],
        'shopName': shopData['shopName'],
        'serviceIds': draft.serviceIds,
        'service': draft.services.map((s) => s.name).join(', '),
        'price': draft.price,
        'durationMinutes': draft.minutes,
        'date': BarberScheduleModel.dateKey(slot.date),
        'day': Timestamp.fromDate(bookingDay(slot.date)),
        'startMinute': slot.startMinute,
        'startTime': slot.startTime.millisecondsSinceEpoch,
        'endTime': slot.endTime.millisecondsSinceEpoch,
        'reservedUntil': slot.reservedUntil.millisecondsSinceEpoch,
        'blocks': slot.blocks,
        'status': 'confirmed',
        'notes': notes.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
    return booking.id;
  }
}