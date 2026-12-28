// Customers pick a named barber (or any free one) when booking.
// Tests the customer choose barber behaviour and expected results.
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
  late FakeFirebaseFirestore db;
  late CustomerAvailabilityRepo repo;
  const ram = SalonBarber(chair: 0, name: 'Ram');
  const sita = SalonBarber(chair: 2, name: 'Sita');

  Future<void> saveTeam(List<SalonBarber> barbers) async {
    final schedule = BarberScheduleModel(
      barberId: 'b1',
      weeklyHours: {BarberScheduleModel.keyForDate(day): const DayHours(540, 600)},
      barbers: barbers,
    );
    await db.collection('schedules').doc('b1').set(schedule.toMap());
  }

  // Prepare the test data before running the checks.
  setUp(() async {
    db = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth(signedIn: true,
        mockUser: MockUser(uid: 'c1', email: 'c@example.com', isEmailVerified: true));
    repo = CustomerAvailabilityRepo(firestore: db, auth: auth);
    day = nepalToday().add(const Duration(days: 2));
    final data = {
      'shopName': 'Style Salon', 'barberName': 'Owner', 'address': 'Kathmandu',
      'acceptingClients': true, 'services': ['haircut'], 'prices': {'haircut': 650},
    };
    shop = ShopModel.fromFirestore('b1', data);
    await db.collection('shops').doc('b1').set(data);
    await db.collection('users').doc('c1').set(
        {'name': 'Gita', 'contact': '+9779800000000', 'role': 'customer', 'approvalStatus': 'approved'});
    await saveTeam([ram, sita]);
  });

  Future<List<CustomerBookingSlot>> slots({SalonBarber? chosen}) =>
      repo.getSlots(barbers: [shop], serviceIds: ['haircut'], serviceMinutes: 30, date: day, chosen: chosen);

  test('the salon\'s barbers are listed', () async {
    // Check the result against what this test expects.
    expect((await repo.getBarbers('b1')).map((b) => b.name), ['Ram', 'Sita']);
  });

  test('a missing schedule is not an unnamed team', () async {
    await db.collection('schedules').doc('b1').delete();
    await expectLater(repo.getBarbers('b1'), throwsStateError);
  });

  test('any barber: both chairs count, and the slot says so', () async {
    final any = await slots();
    expect(any.map((s) => s.startMinute), [540, 570]);
    expect(any.first.freeChairs, 2);
    expect(any.first.namedTeam, isTrue);
    expect(any.first.chosenBarber, isNull);
  });

  test('a chosen barber books their own chair', () async {
    final withSita = await slots(chosen: sita);
    expect(withSita.first.chosenBarber!.name, 'Sita');
    expect(withSita.first.chair, 2);

    final id = repo.newBookingId();
    await repo.reserve(CustomerSlotDraft(slot: withSita.first, serviceIds: ['haircut']), bookingId: id);
    final booking = await db.collection('bookings').doc(id).get();
    expect(booking['chair'], 2);
    expect(booking['assignedBarberName'], 'Sita');
    expect(booking['barberName'], 'Owner');
    expect((await repo.dayRef('b1', day, 2).get())['occupied'], [18]);
    expect((await repo.dayRef('b1', day, 0).get()).exists, isFalse); // Ram still free
  });

  test('a chair rename does not rewrite appointment history', () async {
    final slot = (await slots(chosen: sita)).first;
    final id = repo.newBookingId();
    await repo.reserve(CustomerSlotDraft(slot: slot, serviceIds: ['haircut']), bookingId: id);
    await saveTeam([ram, sita.copyWith(name: 'Maya')]);
    final ref = db.collection('bookings').doc(id);
    final data = (await ref.get()).data()!;
    final original = CustomerAppointment.fromMap(id, data);
    expect(original.barberLabel, 'Sita');
    data.remove('assignedBarberName');
    expect(CustomerAppointment.fromMap(id, data).barberLabel, 'Shop contact · Owner');

    final next = (await slots(chosen: ram)).last;
    await repo.reschedule(original, CustomerSlotDraft(slot: next, serviceIds: ['haircut']), '');
    expect((await ref.get())['assignedBarberName'], 'Ram');
  });

  test('any barber saves the actual free team member', () async {
    await repo.dayRef('b1', day, 0).set({'occupied': [18]});
    final slot = (await slots()).first;
    final id = repo.newBookingId();
    await repo.reserve(CustomerSlotDraft(slot: slot, serviceIds: ['haircut']), bookingId: id);
    expect((await db.collection('bookings').doc(id).get())['assignedBarberName'], 'Sita');
  });

  test('a busy barber hides that time; any barber still offers it', () async {
    await repo.dayRef('b1', day, 0).set({'occupied': [18]}); // Ram busy at 09:00
    expect((await slots(chosen: ram)).map((s) => s.startMinute), [570]);
    final any = await slots();
    expect(any.first.startMinute, 540);
    expect(any.first.chair, 2);
  });

  test('a barber on their day off has no times, and an old choice cannot be booked', () async {
    final stale = (await slots(chosen: sita)).first;
    await saveTeam([ram, sita.copyWith(offDays: [BarberScheduleModel.keyForDate(day)])]);
    expect(await slots(chosen: sita), isEmpty);
    await expectLater(
      repo.reserve(CustomerSlotDraft(slot: stale, serviceIds: ['haircut']), bookingId: repo.newBookingId()),
      throwsA(isA<StateError>().having((e) => e.message, 'message', contains('Sita is no longer working'))),
    );
  });

  test('a renamed or removed barber is not offered under the old name', () async {
    await saveTeam([ram, const SalonBarber(chair: 2, name: 'Sita Rai')]);
    expect(await slots(chosen: sita), isEmpty);
    await saveTeam([ram]);
    expect(await slots(chosen: sita), isEmpty);
    expect((await slots()).first.freeChairs, 1);
  });

  test('salons without named barbers work as before', () async {
    await db.collection('schedules').doc('b1').set(BarberScheduleModel(
      barberId: 'b1', weeklyHours: {BarberScheduleModel.keyForDate(day): const DayHours(540, 600)},
    ).toMap());
    expect(await repo.getBarbers('b1'), isEmpty);
    final any = await slots();
    expect(any.first.namedTeam, isFalse);
    expect(any.first.chosenBarber, isNull);
  });
}