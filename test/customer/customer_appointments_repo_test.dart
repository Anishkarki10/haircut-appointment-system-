// Tests the customer appointments repo behaviour and expected results.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/model/shared/booking_slot.dart';
import 'package:haircut_appointment_booking_system/repo/customer/customer_appointments_repo.dart';

void main() {
  late DateTime day;
  late FakeFirebaseFirestore fakeFirestore;
  late CustomerAppointmentsRepo repo;

  // Prepare the test data before running the checks.
  setUp(() async {
    fakeFirestore = FakeFirebaseFirestore();
    final user = MockUser(
      uid: 'c1',
      email: 'customer@example.com',
      isEmailVerified: true,
    );
    final auth = MockFirebaseAuth(signedIn: true, mockUser: user);
    repo = CustomerAppointmentsRepo(firestore: fakeFirestore, auth: auth);

    day = nepalToday().add(const Duration(days: 2));
    final start = bookingInstant(day, 540);
    await fakeFirestore.collection('bookings').doc('visit').set({
      'customerId': 'c1',
      'barberId': 'b1',
      'date': BarberScheduleModel.dateKey(day),
      'startTime': start.millisecondsSinceEpoch,
      'endTime': start.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
      'durationMinutes': 30,
      'price': 500,
      'status': 'confirmed',
      'blocks': [18],
    });
    await fakeFirestore.collection('bookingDays').doc('b1')
        .collection('dates').doc(BarberScheduleModel.dateKey(day))
        .set({'occupied': [18, 19]});
  });

  test('watchMyAppointments returns only the signed-in customer visits', () async {
    final bookings = fakeFirestore.collection('bookings');
    final visit = await bookings.doc('visit').get();
    await bookings.doc('other').set({...visit.data()!, 'customerId': 'c2'});

    final result = await repo.watchMyAppointments('c1').first;

    // Check the result against what this test expects.
    expect(result.appointments.single.id, 'visit');
    expect(result.unreadable, 0);
  });

  test('a customer cannot request appointments for another account', () async {
    await expectLater(repo.watchMyAppointments('c2').first, throwsStateError);
  });

  test('a reassigned appointment must be reopened before editing', () async {
    final original = (await repo.watchMyAppointments('c1').first).appointments.single;
    final ref = fakeFirestore.collection('bookings').doc('visit');
    await ref.update({'assignedBarberName': 'Sita'});
    await expectLater(repo.updateNotes('visit', 'Cut', original: original), throwsStateError);
    await expectLater(repo.cancelAppointment('visit', original: original), throwsStateError);
    expect((await ref.get())['status'], 'confirmed');
  });

  test('updateNotes saves trimmed notes', () async {
    await repo.updateNotes('visit', '  Short haircut  ');

    final saved = await fakeFirestore.collection('bookings').doc('visit').get();
    expect(saved['notes'], 'Short haircut');
  });

  test('cancelAppointment keeps the booking with cancelled status', () async {
    await repo.cancelAppointment('visit');

    final saved = await fakeFirestore.collection('bookings').doc('visit').get();
    expect(saved['status'], 'cancelled');
  });

  test('cancellation frees only the booked time block', () async {
    await repo.cancelAppointment('visit');

    final saved = await fakeFirestore.collection('bookingDays').doc('b1')
        .collection('dates').doc(BarberScheduleModel.dateKey(day)).get();
    expect(saved['occupied'], [19]);
  });
}