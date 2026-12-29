// Used by Customer and barber · Booking Time and Schedule.
// Checks working hours and reserved slots before accepting a time.
// Reads shop schedules and reserves or moves bookings using Firestore transactions.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/barber_schedule_model.dart';
import '../model/booking_slot.dart';
import '../model/appointment.dart';
import '../model/shop_model.dart';

// Customers read only public schedules and occupied blocks, not other bookings.
class CustomerAvailabilityRepo {
  CustomerAvailabilityRepo({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : db = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore db;
  final FirebaseAuth auth;

  // Opening hours on the shop details page, including cached readings.
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchSchedule(String shopId) {
    return db.collection('schedules').doc(shopId)
        .snapshots(includeMetadataChanges: true);
  }

  // Load the original shop when moving an existing appointment.
  Future<ShopModel> getShopForReschedule(String shopId) async {
    final doc = await db.collection('shops').doc(shopId).get();
    final data = doc.data();
    if (data == null) throw StateError('Barber unavailable');
    return ShopModel.fromFirestore(doc.id, data);
  }

  // Salon capacity: one day document per chair (see chairDayId).
  DocumentReference<Map<String, dynamic>> dayRef(String barberId, DateTime date, [int chair = 0]) =>
      db.collection('bookingDays').doc(barberId).collection('dates')
          .doc(chairDayId(BarberScheduleModel.dateKey(date), chair));

  // The chairs (barbers) working on this date, lowest first. Empty when closed.
  List<int> chairsOn(BarberScheduleModel schedule, DateTime date) =>
      schedule.chairsOn(bookingDay(date));

  // Checks the saved occupied booking blocks.
  Set<int> readOccupied(Map<String, dynamic>? data) {
    if (data == null) return {};
    final blocks = data['occupied'];
    if (blocks is! List || blocks.any((b) => b is! int || b < 0 || b >= 48) ||
        blocks.toSet().length != blocks.length) {
      throw StateError('Invalid booking availability data');
    }
    return blocks.cast<int>().toSet();
  }

  // Checks and loads a published schedule.
  BarberScheduleModel? readSchedule(String id, Map<String, dynamic>? data) {
    // Never guess opening hours if a barber has not saved their schedule.
    if (data == null || data['barberId'] != id || data['weeklyHours'] is! Map ||
        data['breaks'] is! List || data['daysOff'] is! List) {
      return null;
    }
    final schedule = BarberScheduleModel.fromMap(id, data);
    // The server uses the published slot map. Never offer a time from a
    // legacy schedule, or when that map disagrees with saved break details.
    return schedule.hasCurrentBookingBlocks(data) ? schedule : null;
  }

  // The salon's named barbers, for "Choose a barber". Empty when it has none.
  Future<List<SalonBarber>> getBarbers(String shopId) async {
    final doc = await db.collection('schedules').doc(shopId).get(const GetOptions(source: Source.server));
    final schedule = readSchedule(shopId, doc.data());
    if (schedule == null) throw StateError('Schedule unavailable.');
    return schedule.barbers;
  }

  // Chairs to look at: every working chair, or only [chosen]'s chair when
  // the customer picked a barber (empty if they are off that day).
  List<int> chairsFor(BarberScheduleModel schedule, DateTime date, SalonBarber? chosen) {
    final chairs = chairsOn(schedule, date);
    if (chosen == null) return chairs;
    final current = schedule.barberOnChair(chosen.chair);
    if (current == null || current.name != chosen.name) return [];
    return chairs.where((c) => c == chosen.chair).toList();
  }

  // [chosen]: only that barber's free times. Null means any free barber.
  // Each salon's times use its own service lengths; [serviceMinutes] is only
  // used when moving a confirmed booking, which keeps its booked length.
  Future<List<CustomerBookingSlot>> getSlots({required List<ShopModel> barbers,
    required List<String> serviceIds, required int serviceMinutes,
    required DateTime date, CustomerAppointment? editing, SalonBarber? chosen}) async {
    const server = GetOptions(source: Source.server);
    final slots = <CustomerBookingSlot>[];
    Map<String, dynamic>? original;
    if (editing != null) {
      original = (await db.collection('bookings').doc(editing.id).get(server)).data();
      if (original == null || original['customerId'] != auth.currentUser?.uid ||
          !editing.sameBooking(CustomerAppointment.fromMap(editing.id, original)) ||
          !editing.canCancel(DateTime.now())) {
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
      // Future.wait keeps the order, so days[i] is chair chairs[i].
      final chairs = chairsFor(schedule, date, chosen);
      final days = await Future.wait([
        for (final chair in chairs) dayRef(shop.placeId, date, chair).get(server),
      ]);
      final occupiedByChair = [for (final day in days) readOccupied(day.data())];
      // When rescheduling, the customer's own booking does not block itself.
      if (original != null && original['barberId'] == shop.placeId &&
          original['date'] == BarberScheduleModel.dateKey(date)) {
        final chair = original['chair'] is int ? original['chair'] as int : 0;
        if (chair < 0) throw StateError('Invalid chair number.');
        if (chairs.contains(chair)) {
          occupiedByChair[chairs.indexOf(chair)].removeAll((original['blocks'] as List).cast<int>());
        }
      }
      final keepLength = editing != null && editing.status != 'pending';
      final minutes = keepLength ? serviceMinutes : shop.totalMinutesFor(serviceIds);
      final free = availableChairSlots(barber: shop, schedule: schedule,
          date: date, serviceMinutes: minutes, occupiedByChair: occupiedByChair, chairs: chairs);
      slots.addAll(chosen != null
          ? free.map((s) => s.withBarber(chosen))
          : schedule.hasNamedBarbers ? free.map((s) => s.withAnyBarber()) : free);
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
    try {
      // Apply the related Firestore writes together in one transaction.
      await db.runTransaction((tx) async {
        final profile = (await tx.get(db.collection('users').doc(user.uid))).data();
        final shopData = (await tx.get(db.collection('shops').doc(barberId))).data();
        final schedule = readSchedule(barberId,
            (await tx.get(db.collection('schedules').doc(barberId))).data());
        if (profile == null || (profile['role'] ?? 'customer') != 'customer' ||
            (profile['approvalStatus'] ?? 'approved') != 'approved' || shopData == null || schedule == null) {
          throw StateError('Booking is no longer available');
        }
        final shop = ShopModel.fromFirestore(barberId, shopData);
        if (!shop.acceptingClients || shop.name != slot.barber.name || shop.barberName != slot.barber.barberName ||
            shop.address != slot.barber.address) {
          throw StateError('Shop details changed. Go back and review the updated listing.');
        }
        if (!draft.serviceIds.every(shop.services.contains)) throw StateError('Services changed');
        if (draft.services.any((service) => shop.priceOf(service) != slot.barber.priceOf(service))) {
          throw StateError('Service prices changed. Return to Discover, refresh shops and review the new prices before booking.');
        }
        if (draft.services.any((service) => shop.minutesOf(service) != slot.barber.minutesOf(service))) {
          throw StateError('A service now takes a different time. Go back and choose your time again.');
        }
        // Read every chair, then take the first one free at this time.
        // Only the chosen barber's chair, if the customer picked one.
        final chairs = chairsFor(schedule, slot.date, slot.chosenBarber);
        if (slot.chosenBarber != null && chairs.isEmpty) {
          throw StateError('${slot.chosenBarber!.name} is no longer working then. Choose another time or barber.');
        }
        final occupiedByChair = <Set<int>>[];
        for (final chair in chairs) {
          occupiedByChair.add(readOccupied((await tx.get(dayRef(barberId, slot.date, chair))).data()));
        }
        final available = availableChairSlots(barber: shop, schedule: schedule,
            date: slot.date, serviceMinutes: draft.minutes, occupiedByChair: occupiedByChair, chairs: chairs);
        final free = available.where((s) => s.startMinute == slot.startMinute).firstOrNull;
        if (free == null) {
          throw StateError('This slot is no longer available. Choose another time.');
        }
        if (auth.currentUser?.uid != user.uid) throw StateError('Account changed.');
        // No reads after this point. Firestore retries if the day changes.
        final occupied = occupiedByChair[chairs.indexOf(free.chair)]..addAll(slot.blocks);
        tx.set(dayRef(barberId, slot.date, free.chair),
            {'occupied': occupied.toList()..sort(), 'lastBookingId': booking.id});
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
          // Auto-accept: a free chair confirms the booking straight away.
          'status': 'confirmed',
          'notes': notes.trim(),
          'createdAt': FieldValue.serverTimestamp(),
          'chair': free.chair,
          'assignedBarberName': schedule.barberOnChair(free.chair)?.name ?? '',
        });
      });
    } catch (_) {
      // A connection can fail after a commit. Check the same ID on the server
      // before reporting failure, so retrying cannot create a second booking.
      try {
        final saved = (await booking.get(const GetOptions(source: Source.server))).data();
        if (auth.currentUser?.uid == user.uid && saved != null && saved['customerId'] == user.uid &&
            saved['barberId'] == barberId && saved['status'] == 'confirmed' &&
            saved['startTime'] == slot.startTime.millisecondsSinceEpoch &&
            saved['price'] == draft.price && saved['durationMinutes'] == draft.minutes &&
            saved['notes'] == notes.trim() &&
            (slot.chosenBarber == null ||
                (saved['chair'] == slot.chosenBarber!.chair &&
                    saved['assignedBarberName'] == slot.chosenBarber!.name))) {
          final ids = saved['serviceIds'];
          if (ids is List && ids.length == draft.serviceIds.length &&
              draft.serviceIds.every(ids.contains)) {
            return booking.id;
          }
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
    await db.runTransaction((tx) async {
      final before = (await tx.get(booking)).data();
      if (auth.currentUser?.uid != user.uid || before == null || before['customerId'] != user.uid) throw StateError('Appointment not found.');
      final current = CustomerAppointment.fromMap(original.id, before);
      // A confirmed booking keeps the price it was booked at, even if the
      // salon has changed its prices since (the rules require the same price).
      final price = current.status == 'pending' ? draft.price : original.price;
      // A retry after a successful move should not release the new locks again.
      if (current.status == original.status && current.barberId == slot.barber.placeId &&
          (slot.chosenBarber == null ||
              (current.chair == slot.chosenBarber!.chair &&
                  current.assignedBarberName == slot.chosenBarber!.name)) &&
          current.startTime == slot.startTime && current.price == price &&
          current.durationMinutes == draft.minutes && current.notes == notes.trim() &&
          current.serviceIds.length == draft.serviceIds.length && draft.serviceIds.every(current.serviceIds.contains) &&
          !current.sameBooking(original)) {
        return;
      }
      if (!current.canCancel(DateTime.now()) || !current.sameBooking(original)) {
        throw StateError('Appointment changed. Reopen its details.');
      }
      if (current.status != 'pending' && (slot.barber.placeId != current.barberId ||
          draft.serviceIds.toSet().length != current.serviceIds.toSet().length ||
          !draft.serviceIds.every(current.serviceIds.contains))) {
        throw StateError('Confirmed bookings can only change date and time.');
      }
      // Salon capacity: the old booking's own chair document.
      final oldChair = before['chair'] is int ? before['chair'] as int : 0;
      final oldDay = db.collection('bookingDays').doc(current.barberId).collection('dates')
          .doc(chairDayId(before['date'] as String, oldChair));
      final oldOccupied = readOccupied((await tx.get(oldDay)).data());
      final oldBlocks = (before['blocks'] as List).cast<int>();
      if (oldBlocks.isEmpty || !oldBlocks.every(oldOccupied.contains)) throw StateError('Reservation data inconsistent.');
      oldOccupied.removeAll(oldBlocks);
      final shopData = (await tx.get(db.collection('shops').doc(slot.barber.placeId))).data();
      final schedule = readSchedule(slot.barber.placeId,
          (await tx.get(db.collection('schedules').doc(slot.barber.placeId))).data());
      if (shopData == null || schedule == null) throw StateError('Barber unavailable.');
      final shop = ShopModel.fromFirestore(slot.barber.placeId, shopData);
      if (!shop.acceptingClients || shop.name != slot.barber.name ||
          shop.barberName != slot.barber.barberName || shop.address != slot.barber.address) {
        throw StateError('Shop details changed. Check the listing again.');
      }
      if (current.status == 'pending' &&
          draft.services.any((service) => shop.minutesOf(service) != slot.barber.minutesOf(service))) {
        throw StateError('Service duration changed. Choose a new time.');
      }
      if (!draft.serviceIds.every(shop.services.contains)) {
        throw StateError('Services changed. Reopen the shop and select services again.');
      }
      if (current.status == 'pending' && draft.services.any((service) =>
      shop.priceOf(service) != slot.barber.priceOf(service))) {
        throw StateError('Service prices changed. Reopen the shop and review the new prices.');
      }
      // Read every chair on the new date. The old chair is already read,
      // without the booking's own blocks, so it is not read twice.
      final chairs = chairsFor(schedule, slot.date, slot.chosenBarber);
      final occupiedByChair = <Set<int>>[];
      for (final chair in chairs) {
        final ref = dayRef(slot.barber.placeId, slot.date, chair);
        occupiedByChair.add(ref.path == oldDay.path ? oldOccupied : readOccupied((await tx.get(ref)).data()));
      }
      final free = availableChairSlots(barber: shop, schedule: schedule, date: slot.date,
          serviceMinutes: draft.minutes, occupiedByChair: occupiedByChair, chairs: chairs)
          .where((s) => s.startMinute == slot.startMinute).firstOrNull;
      if (!draft.serviceIds.every(shop.services.contains) || free == null) {
        throw StateError('Time no longer available. Choose another time.');
      }
      if (auth.currentUser?.uid != user.uid) throw StateError('Account changed.');
      final target = dayRef(slot.barber.placeId, slot.date, free.chair);
      final sameDay = oldDay.path == target.path;
      final occupied = occupiedByChair[chairs.indexOf(free.chair)]..addAll(slot.blocks);
      if (!sameDay) tx.update(oldDay, {'occupied': oldOccupied.toList()..sort(), 'lastBookingId': original.id});
      tx.set(target, {'occupied': occupied.toList()..sort(), 'lastBookingId': original.id});
      tx.update(booking, {
        'barberId': shop.placeId, 'barberName': shopData['barberName'], 'shopName': shopData['shopName'],
        'serviceIds': draft.serviceIds,
        'service': current.status == 'confirmed' && current.savedServices.trim().isNotEmpty
            ? current.savedServices
            : draft.services.map((s) => s.name).join(', '),
        'price': price, 'durationMinutes': draft.minutes,
        'date': BarberScheduleModel.dateKey(slot.date), 'day': Timestamp.fromDate(bookingDay(slot.date)),
        'startMinute': slot.startMinute, 'startTime': slot.startTime.millisecondsSinceEpoch,
        'endTime': slot.endTime.millisecondsSinceEpoch, 'reservedUntil': slot.reservedUntil.millisecondsSinceEpoch,
        'blocks': slot.blocks, 'notes': notes.trim(), 'updatedAt': FieldValue.serverTimestamp(),
        'chair': free.chair,
        'assignedBarberName': schedule.barberOnChair(free.chair)?.name ?? '',
      });
    });
    return original.id;
  }
}