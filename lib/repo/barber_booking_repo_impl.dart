// Used by Barber · Appointments and Booking History.
// Reads bookings and saves barber actions in Firestore.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../model/barber_booking_model.dart';
import '../model/barber_schedule_model.dart';
import '../model/booking_slot.dart';
import '../model/shop_model.dart';
import 'barber_booking_repo.dart';
import 'availability_repo.dart';

class BarberBookingRepoImpl implements BarberBookingRepo {
  final db = FirebaseFirestore.instance;

  late final CollectionReference<Map<String, dynamic>> collection = db.collection('bookings');

  // firestore.rules only lets a barber read bookings with their own barberId,
  // so the query must filter on barberId.
  @override
  Future<List<BarberBookingModel>> getBookingsByDate(String barberId, String date) async {
    final res = await collection
        .where('barberId', isEqualTo: barberId)
        .where('date', isEqualTo: date)
        .get();
    final List<BarberBookingModel> allBookings = [];

    for (int i = 0; i < res.docs.length; i++) {
      allBookings.add(BarberBookingModel.fromMap(res.docs[i].id, res.docs[i].data()));
    }

    // Earliest booking first.
    allBookings.sort((a, b) => a.startMinute.compareTo(b.startMinute));
    return allBookings;
  }

  // One query for the next days. Firestore allows up to 30 values in
  // whereIn, and barberId + date equality needs no extra index.
  @override
  Future<List<BarberBookingModel>> getBookingsForDates(String barberId, List<String> dates) async {
    if (dates.isEmpty) return [];
    final res = await collection
        .where('barberId', isEqualTo: barberId)
        .where('date', whereIn: dates.take(30).toList())
        .get();
    final List<BarberBookingModel> allBookings = [];

    for (int i = 0; i < res.docs.length; i++) {
      allBookings.add(BarberBookingModel.fromMap(res.docs[i].id, res.docs[i].data()));
    }

    // Earliest day first, then earliest time.
    allBookings.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.startMinute.compareTo(b.startMinute);
    });
    return allBookings;
  }
  // Same query as getBookingsForDates, but live.
  @override
  Stream<List<BarberBookingModel>> watchBookingsForDates(String barberId, List<String> dates) {
    if (dates.isEmpty) return Stream.value([]);
    return collection
        .where('barberId', isEqualTo: barberId)
        .where('date', whereIn: dates.take(30).toList())
        .snapshots()
        .map((res) => [
              for (final doc in res.docs) BarberBookingModel.fromMap(doc.id, doc.data()),
            ]);
  }

  // Equality on two fields needs no extra index.
  @override
  Future<List<BarberBookingModel>> getCustomerVisits(String barberId, String customerId) async {
    final res = await collection
        .where('barberId', isEqualTo: barberId)
        .where('customerId', isEqualTo: customerId)
        .get();
    final List<BarberBookingModel> visits = [];

    for (int i = 0; i < res.docs.length; i++) {
      visits.add(BarberBookingModel.fromMap(res.docs[i].id, res.docs[i].data()));
    }

    // Newest first.
    visits.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.startMinute.compareTo(a.startMinute);
    });
    return visits;
  }

  // Check the latest booking in a transaction before changing its status.
  @override
  Future<void> updateStatus(BarberBookingModel booking, String status) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid != booking.barberId) {
      throw StateError('Sign in to the assigned barber account.');
    }
    if (status != 'completed' && status != 'noShow') {
      throw StateError('Unsupported booking status.');
    }
    final ref = collection.doc(booking.id);
    final date = booking.date;
    final startMinute = booking.startMinute;
    await db.runTransaction((transaction) async {
      final data = (await transaction.get(ref)).data();
      if (data == null || data['barberId'] != uid ||
          data['date'] != date || data['startMinute'] != startMinute) {
        throw StateError('The booking changed. Refresh and try again.');
      }
      if (FirebaseAuth.instance.currentUser?.uid != uid) {
        throw StateError('Account changed.');
      }
      if (data['status'] == status) return;
      final start = data['startTime'];
      if (data['status'] != 'confirmed' || start is! int ||
          start > DateTime.now().millisecondsSinceEpoch) {
        throw StateError('Only started, confirmed bookings can be updated.');
      }
      transaction.update(ref, {'status': status});
    });
  }

  // US37: same steps as a customer cancelling (CustomerAppointmentsRepo
  // .cancel): free the booking's blocks on its chair's day and mark it
  // cancelled, in one transaction. firestore.rules checks both again.
  @override
  Future<void> cancelBooking(BarberBookingModel booking, String reason) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid != booking.barberId) {
      throw StateError('Sign in to the assigned barber account.');
    }
    final text = reason.trim();
    if (text.length < BarberBookingModel.minCancelReason || text.length > BarberBookingModel.maxCancelReason) {
      throw StateError('Give the customer a short reason.');
    }
    final ref = collection.doc(booking.id);
    await db.runTransaction((transaction) async {
      final data = (await transaction.get(ref)).data();
      if (data == null || data['barberId'] != uid ||
          data['date'] != booking.date || data['startMinute'] != booking.startMinute) {
        throw StateError('The booking changed. Refresh and try again.');
      }
      if (data['status'] == 'cancelled') return; // already done (a retry)
      final start = data['startTime'];
      if ((data['status'] != 'confirmed' && data['status'] != 'pending') ||
          start is! int || start <= DateTime.now().millisecondsSinceEpoch) {
        throw StateError('Only bookings that have not started can be cancelled.');
      }
      final date = data['date'];
      final blocks = data['blocks'];
      if (date is! String || blocks is! List || blocks.isEmpty ||
          blocks.any((b) => b is! int || b < 0 || b >= 48)) {
        throw StateError('Invalid reservation details.');
      }
      final chair = data['chair'] is int ? data['chair'] as int : 0;
      final day = db.collection('bookingDays').doc(uid).collection('dates').doc(chairDayId(date, chair));
      final occupied = (await transaction.get(day)).data()?['occupied'];
      if (occupied is! List || !blocks.every(occupied.contains)) {
        throw StateError('Reservation data is inconsistent. Refresh and try again.');
      }
      final remaining = occupied.where((b) => !blocks.contains(b)).toList();
      if (FirebaseAuth.instance.currentUser?.uid != uid) {
        throw StateError('Account changed.');
      }
      transaction.update(day, {'occupied': remaining, 'lastBookingId': booking.id});
      transaction.update(ref, {
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancelledBy': 'salon',
        'cancelReason': text,
      });
    });
  }

  // Save the walk-in and its chair lock together, like a customer booking
  // (see CustomerAvailabilityRepo.reserve). firestore.rules checks it again.
  @override
  Future<BarberBookingModel> addWalkIn({
    required String barberId,
    required DateTime date,
    required int startMinute,
    required List<String> serviceIds,
    String name = '',
    String phone = '',
    int? chair,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid != barberId) {
      throw StateError('Sign in to your salon account.');
    }
    final customerName = name.trim().isEmpty ? 'Walk-in' : name.trim();
    final customerPhone = phone.trim();
    if (customerName.length > 60 || customerPhone.length > 20 || serviceIds.isEmpty) {
      throw StateError('Check the walk-in details.');
    }
    // Same helpers the customer booking uses: chair documents and schedule.
    final days = CustomerAvailabilityRepo(firestore: db);
    final ref = collection.doc();
    late BarberBookingModel saved;

    await db.runTransaction((tx) async {
      final shopData = (await tx.get(db.collection('shops').doc(barberId))).data();
      final schedule = days.readSchedule(barberId,
          (await tx.get(db.collection('schedules').doc(barberId))).data());
      if (shopData == null || schedule == null) {
        throw StateError('Publish your salon and save your hours first.');
      }
      final shop = ShopModel.fromFirestore(barberId, shopData);
      if (!shop.acceptingClients) {
        throw StateError('Turn on "Accepting clients" in your profile to add walk-ins.');
      }
      if (!serviceIds.every(shop.services.contains)) {
        throw StateError('Pick services your salon offers.');
      }
      final minutes = CustomerSlotDraft(
        slot: CustomerBookingSlot(barber: shop, date: date, startMinute: startMinute, serviceMinutes: 0),
        serviceIds: serviceIds,
      ).minutes;
      // Read every chair, then take the first one free at this time.
      // A walk-in may start in the half hour already running.
      // Only the picked barber's chair, if the owner picked one.
      final chairs = days.chairsOn(schedule, date).where((c) => chair == null || c == chair).toList();
      if (chair != null && chairs.isEmpty) {
        throw StateError("That barber isn't working then. Pick another barber.");
      }
      final occupiedByChair = <Set<int>>[];
      for (final chair in chairs) {
        occupiedByChair.add(days.readOccupied((await tx.get(days.dayRef(barberId, date, chair))).data()));
      }
      final free = availableChairSlots(barber: shop, schedule: schedule, date: date,
          serviceMinutes: minutes, occupiedByChair: occupiedByChair, chairs: chairs,
          now: DateTime.now().subtract(const Duration(minutes: 30)))
          .where((s) => s.startMinute == startMinute)
          .firstOrNull;
      if (free == null) {
        throw StateError('That time is no longer free. Pick another time.');
      }
      final draft = CustomerSlotDraft(slot: free, serviceIds: serviceIds);
      final dateKey = BarberScheduleModel.dateKey(date);

      // No reads after this point. Firestore retries if the day changes.
      final occupied = occupiedByChair[chairs.indexOf(free.chair)]..addAll(free.blocks);
      tx.set(days.dayRef(barberId, date, free.chair),
          {'occupied': occupied.toList()..sort(), 'lastBookingId': ref.id});
      tx.set(ref, {
        // The salon owns its walk-ins.
        'customerId': uid,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'barberId': barberId,
        'barberName': shopData['barberName'],
        'shopName': shopData['shopName'],
        'serviceIds': draft.serviceIds,
        'service': draft.services.map((s) => s.name).join(', '),
        'price': draft.price,
        'durationMinutes': draft.minutes,
        'date': dateKey,
        'day': Timestamp.fromDate(bookingDay(date)),
        'startMinute': startMinute,
        'startTime': free.startTime.millisecondsSinceEpoch,
        'endTime': free.endTime.millisecondsSinceEpoch,
        'reservedUntil': free.reservedUntil.millisecondsSinceEpoch,
        'blocks': free.blocks,
        'status': 'confirmed',
        'notes': '',
        'createdAt': FieldValue.serverTimestamp(),
        'chair': free.chair,
        'walkIn': true,
      });
      saved = BarberBookingModel(
        id: ref.id,
        barberId: barberId,
        customerId: uid,
        customerName: customerName,
        customerPhone: customerPhone,
        service: draft.services.map((s) => s.name).join(', '),
        price: draft.price,
        date: dateKey,
        startMinute: startMinute,
        durationMinutes: draft.minutes,
        status: 'confirmed',
        walkIn: true,
        chair: free.chair,
      );
    });
    return saved;
  }
}
