// Tests the customer availability repo behaviour and expected results.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/model/shared/appointment.dart';
import 'package:haircut_appointment_booking_system/model/shared/booking_slot.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
import 'package:haircut_appointment_booking_system/repo/shared/availability_repo.dart';

void main() {
  late DateTime day;
  late ShopModel shop;
  late FakeFirebaseFirestore fakeFirestore;
  late CustomerAvailabilityRepo repo;

  // Prepare the test data before running the checks.
  setUp(() async {
    fakeFirestore = FakeFirebaseFirestore();
    final user = MockUser(
      uid: 'c1',
      email: 'customer@example.com',
      isEmailVerified: true,
    );
    final auth = MockFirebaseAuth(signedIn: true, mockUser: user);
    repo = CustomerAvailabilityRepo(firestore: fakeFirestore, auth: auth);

    day = nepalToday().add(const Duration(days: 2));
    final data = {
      'shopName': 'Style Salon',
      'barberName': 'Alex',
      'address': 'Kathmandu',
      'acceptingClients': true,
      'services': ['haircut'],
      'prices': {'haircut': 650},
    };
    shop = ShopModel.fromFirestore('b1', data);
    await fakeFirestore.collection('shops').doc('b1').set(data);
    await fakeFirestore.collection('users').doc('c1').set({
      'name': 'Bikrant Basnet',
      'contact': '+9779800000000',
      'role': 'customer',
      'approvalStatus': 'approved',
    });

    // One chair open from 9 to 10, even on a weekend.
    final schedule = BarberScheduleModel(
      barberId: 'b1',
      weeklyHours: {
        BarberScheduleModel.keyForDate(day): const DayHours(540, 600),
      },
    );
    await fakeFirestore.collection('schedules').doc('b1').set(schedule.toMap());
  });

  // Calculates free slots using the current shop, schedule and occupied blocks.
  Future<List<CustomerBookingSlot>> getSlots() {
    return repo.getSlots(
      barbers: [shop],
      serviceIds: ['haircut'],
      serviceMinutes: 30,
      date: day,
    );
  }

  CustomerSlotDraft draft(int minute) {
    final slot = CustomerBookingSlot(
      barber: shop,
      date: day,
      startMinute: minute,
      serviceMinutes: 30,
    );
    return CustomerSlotDraft(slot: slot, serviceIds: ['haircut']);
  }

  test('watchSchedule reads the published opening hours', () async {
    final doc = await repo.watchSchedule('b1').first;
    // Check the result against what this test expects.
    expect(doc.exists, isTrue);
    expect(doc.data()?['weeklyHours'], isA<Map>());
  });

  test('getShopForReschedule returns the original shop', () async {
    final result = await repo.getShopForReschedule('b1');
    expect(result.placeId, shop.placeId);
    expect(result.name, shop.name);
  });

  test('getShopForReschedule rejects a missing shop', () async {
    await expectLater(repo.getShopForReschedule('missing'), throwsStateError);
  });

  test('getSlots returns both half-hour slots', () async {
    final slots = await getSlots();

    expect(slots.map((slot) => slot.startMinute), [540, 570]);
  });

  test('getSlots hides an occupied time', () async {
    await repo.dayRef('b1', day).set({'occupied': [18]});

    final slots = await getSlots();

    expect(slots.single.startMinute, 570);
  });

  test('reserve confirms the booking at the shop price', () async {
    final id = repo.newBookingId();
    await repo.reserve(draft(540), bookingId: id);

    final booking = await fakeFirestore.collection('bookings').doc(id).get();
    expect(booking['customerId'], 'c1');
    expect(booking['status'], 'confirmed');
    expect(booking['price'], 650);
    final occupied = await repo.dayRef('b1', day).get();
    expect(occupied['occupied'], [18]);
  });

  test('a second booking cannot take the same chair and time', () async {
    await repo.reserve(draft(540), bookingId: repo.newBookingId());

    await expectLater(
      repo.reserve(draft(540), bookingId: repo.newBookingId()),
      throwsStateError,
    );

    final bookings = await fakeFirestore.collection('bookings').get();
    expect(bookings.docs.length, 1);
  });

  test('reschedule moves the booking and frees the old slot', () async {
    final id = repo.newBookingId();
    await repo.reserve(draft(540), bookingId: id);
    final ref = fakeFirestore.collection('bookings').doc(id);
    final saved = await ref.get();
    final original = CustomerAppointment.fromMap(id, saved.data()!);

    await repo.reschedule(original, draft(570), 'Later time');

    final updated = await ref.get();
    expect(updated['startMinute'], 570);
    expect(updated['price'], 650);
    final slots = await getSlots();
    expect(slots.single.startMinute, 540);
  });
}