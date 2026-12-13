import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/barber_schedule_model.dart';
import '../model/customer_booking_slot.dart';
import '../model/customer_appointment.dart';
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
    final schedule = BarberScheduleModel.fromMap(id, data);
    // The server uses the published slot map. Never offer a time from a
    // legacy schedule, or when that map disagrees with saved break details.
    return schedule.hasCurrentBookingBlocks(data) ? schedule : null;
  }

  Future<List<CustomerBookingSlot>> getSlots({required List<ShopModel> barbers,
    required List<String> serviceIds, required int serviceMinutes,
    required DateTime date, CustomerAppointment? editing}) async {
    const server = GetOptions(source: Source.server);
    final slots = <CustomerBookingSlot>[];
    Map<String, dynamic>? original;
    if (editing != null) {
      original = (await db.collection('bookings').doc(editing.id).get(server)).data();
      if (original == null || original['customerId'] != auth.currentUser?.uid ||
          original['startTime'] != editing.startTime.millisecondsSinceEpoch ||
          original['status'] != editing.status || !editing.canCancel(DateTime.now())) {
        throw StateError('Appointment changed. Reopen its details.');
      }
    }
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
      final occupied = readOccupied(day.data());
      if (original != null && original['barberId'] == shop.placeId &&
          original['date'] == BarberScheduleModel.dateKey(date)) {
        occupied.removeAll((original['blocks'] as List).cast<int>());
      }
      slots.addAll(availableBookingSlots(barber: shop, schedule: schedule,
          date: date, serviceMinutes: serviceMinutes, occupied: occupied));
    }
    slots.sort((a, b) {
      final time = a.startMinute.compareTo(b.startMinute);
      return time != 0 ? time : a.barber.name.compareTo(b.barber.name);
    });
    return slots;
  }

  // Generate one ID for the confirmation screen, and reuse it on retry.
  String newBookingId() => db.collection('bookings').doc().id;

  // Re-read the dependencies inside the transaction. The appointment and
  // occupied blocks must commit together; reviewing a time never writes.
  Future<String> reserve(CustomerSlotDraft draft, {
    required String bookingId, String notes = '',
  }) async {
    final user = auth.currentUser;
    if (user == null || !user.emailVerified) throw StateError('Sign in again');
    if (!draft.valid || notes.trim().length > 500 ||
        !RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(bookingId)) {
      throw StateError('Invalid booking');
    }
    final slot = draft.slot;
    final barberId = slot.barber.placeId;
    final booking = db.collection('bookings').doc(bookingId);
    final day = dayRef(barberId, slot.date);
    try {
      await db.runTransaction((tx) async {
        final profile = (await tx.get(db.collection('users').doc(user.uid))).data();
        final shopData = (await tx.get(db.collection('shops').doc(barberId))).data();
        final schedule = readSchedule(barberId,
            (await tx.get(db.collection('schedules').doc(barberId))).data());
        final occupied = readOccupied((await tx.get(day)).data());
        if (profile == null || (profile['role'] ?? 'customer') != 'customer' ||
            (profile['approvalStatus'] ?? 'approved') != 'approved' || shopData == null || schedule == null) {
          throw StateError('Booking is no longer available');
        }
        final shop = ShopModel.fromFirestore(barberId, shopData);
        if (shop.name != slot.barber.name || shop.barberName != slot.barber.barberName ||
            shop.address != slot.barber.address) {
          throw StateError('Shop details changed. Go back and review the updated listing.');
        }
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
    } catch (_) {
      // A connection can fail after a commit. Check the same ID on the server
      // before reporting failure, so retrying cannot create a second booking.
      try {
        final saved = (await booking.get(const GetOptions(source: Source.server))).data();
        if (saved != null && saved['customerId'] == user.uid &&
            saved['barberId'] == barberId && saved['status'] == 'confirmed' &&
            saved['startTime'] == slot.startTime.millisecondsSinceEpoch &&
            saved['price'] == draft.price && saved['durationMinutes'] == draft.minutes &&
            saved['notes'] == notes.trim()) {
          final ids = saved['serviceIds'];
          if (ids is List && ids.length == draft.serviceIds.length &&
              draft.serviceIds.every(ids.contains)) return booking.id;
        }
      } catch (_) {
        // A missing private booking or offline server is not proof of success.
      }
      rethrow;
    }
    return booking.id;
  }
  // Move the existing booking and its locks together, never cancel then rebook.
  Future<String> reschedule(CustomerAppointment original, CustomerSlotDraft draft, String notes) async {
    final user = auth.currentUser;
    if (user == null || !user.emailVerified || !draft.valid || notes.trim().length > 500) {
      throw StateError('Invalid appointment update.');
    }
    final booking = db.collection('bookings').doc(original.id);
    final slot = draft.slot;
    final target = dayRef(slot.barber.placeId, slot.date);
    await db.runTransaction((tx) async {
      final before = (await tx.get(booking)).data();
      if (before == null || before['customerId'] != user.uid) throw StateError('Appointment not found.');
      final current = CustomerAppointment.fromMap(original.id, before);
      // A retry after a successful move should not release the new locks again.
      if (current.status == original.status && current.barberId == slot.barber.placeId &&
          current.startTime == slot.startTime && current.price == draft.price &&
          current.durationMinutes == draft.minutes && current.notes == notes.trim() &&
          current.serviceIds.length == draft.serviceIds.length && draft.serviceIds.every(current.serviceIds.contains) &&
          (current.startTime != original.startTime || current.barberId != original.barberId ||
              current.notes != original.notes || current.serviceIds.join(',') != original.serviceIds.join(','))) return;
      if (!current.canCancel(DateTime.now()) || current.status != original.status ||
          current.startTime != original.startTime || current.barberId != original.barberId ||
          current.notes != original.notes || current.serviceIds.join(',') != original.serviceIds.join(',')) {
        throw StateError('Appointment changed. Reopen its details.');
      }
      if (current.status != 'pending' && (slot.barber.placeId != current.barberId ||
          draft.serviceIds.toSet().length != current.serviceIds.toSet().length ||
          !draft.serviceIds.every(current.serviceIds.contains) || draft.price != current.price)) {
        throw StateError('Confirmed bookings can only change date and time.');
      }
      final oldDay = db.collection('bookingDays').doc(current.barberId).collection('dates').doc(before['date'] as String);
      final oldOccupied = readOccupied((await tx.get(oldDay)).data());
      final oldBlocks = (before['blocks'] as List).cast<int>();
      if (oldBlocks.isEmpty || !oldBlocks.every(oldOccupied.contains)) throw StateError('Reservation data inconsistent.');
      final sameDay = oldDay.path == target.path;
      final occupied = sameDay ? oldOccupied : readOccupied((await tx.get(target)).data());
      final shopData = (await tx.get(db.collection('shops').doc(slot.barber.placeId))).data();
      final schedule = readSchedule(slot.barber.placeId,
          (await tx.get(db.collection('schedules').doc(slot.barber.placeId))).data());
      if (shopData == null || schedule == null) throw StateError('Barber unavailable.');
      final shop = ShopModel.fromFirestore(slot.barber.placeId, shopData);
      oldOccupied.removeAll(oldBlocks);
      if (!draft.serviceIds.every(shop.services.contains) ||
          !availableBookingSlots(barber: shop, schedule: schedule, date: slot.date,
              serviceMinutes: draft.minutes, occupied: occupied).any((s) => s.startMinute == slot.startMinute)) {
        throw StateError('Time no longer available. Choose another time.');
      }
      if (auth.currentUser?.uid != user.uid) throw StateError('Account changed.');
      occupied.addAll(slot.blocks);
      if (!sameDay) tx.update(oldDay, {'occupied': oldOccupied.toList()..sort(), 'lastBookingId': original.id});
      tx.set(target, {'occupied': occupied.toList()..sort(), 'lastBookingId': original.id});
      tx.update(booking, {
        'barberId': shop.placeId, 'barberName': shopData['barberName'], 'shopName': shopData['shopName'],
        'serviceIds': draft.serviceIds, 'service': draft.services.map((s) => s.name).join(', '),
        'price': draft.price, 'durationMinutes': draft.minutes,
        'date': BarberScheduleModel.dateKey(slot.date), 'day': Timestamp.fromDate(bookingDay(slot.date)),
        'startMinute': slot.startMinute, 'startTime': slot.startTime.millisecondsSinceEpoch,
        'endTime': slot.endTime.millisecondsSinceEpoch, 'reservedUntil': slot.reservedUntil.millisecondsSinceEpoch,
        'blocks': slot.blocks, 'notes': notes.trim(), 'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return original.id;
  }
}
