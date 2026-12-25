// US74: a salon sets its own time for standard services.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/shared/service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/model/customer/booking/customer_booking_selection.dart';
import 'package:haircut_appointment_booking_system/model/shared/booking_slot.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
import 'package:haircut_appointment_booking_system/model/shared/user_model.dart';
import 'package:haircut_appointment_booking_system/repo/shared/availability_repo.dart';
import 'package:haircut_appointment_booking_system/repo/shared/shop_repo_impl.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_button.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_walk_in_sheet.dart';

CatalogService service(String id) => serviceCatalog.firstWhere((s) => s.id == id);

Map<String, dynamic> listing({Map<String, int>? durations}) => {
      'shopName': 'Style Salon', 'barberName': 'Owner', 'address': 'Kathmandu',
      'acceptingClients': true, 'services': ['haircut', 'hair_wash'], 'prices': {'haircut': 650},
      'durations': ?durations,
    };

void main() {
  group('models', () {
    test('a salon\'s own time replaces the standard one; others stay standard', () {
      final shop = ShopModel.fromFirestore('b1', listing(durations: {'haircut': 45}));
      expect(shop.minutesOf(service('haircut')), 45);
      expect(shop.minutesOf(service('hair_wash')), 15);
      expect(shop.totalMinutesFor(['haircut', 'hair_wash']), 60);
      expect(ShopModel.fromFirestore('b1', listing()).totalMinutesFor(['haircut', 'hair_wash']), 45);
    });

    test('profiles save times only once the salon has changed one', () {
      final user = UserModel(id: 'b1', firstName: 'A', lastName: 'B', contact: '', email: 'b@x.com', role: 'barber');
      expect(user.toMap().containsKey('durations'), isFalse);
      final changed = user.copyWith(durations: {'haircut': 45});
      expect(changed.toMap()['durations'], {'haircut': 45});
      // Anything that is not a whole number is ignored when read back.
      final read = UserModel.fromMap({...changed.toMap(), 'durations': {'haircut': 45, 'beard': '20'}});
      expect(read.durations, {'haircut': 45});
    });

    test('a booking adds up the salon\'s own times', () {
      final shop = ShopModel.fromFirestore('b1', listing(durations: {'haircut': 45}));
      final draft = CustomerSlotDraft(
        slot: CustomerBookingSlot(barber: shop, date: DateTime(2099), startMinute: 540, serviceMinutes: 60),
        serviceIds: ['haircut', 'hair_wash'],
      );
      expect(draft.minutes, 60);
      expect(draft.valid, isTrue);
    });
  });

  group('finding times and booking', () {
    late DateTime day;
    late FakeFirebaseFirestore db;
    late CustomerAvailabilityRepo repo;

    setUp(() async {
      db = FakeFirebaseFirestore();
      repo = CustomerAvailabilityRepo(firestore: db, auth: MockFirebaseAuth(signedIn: true,
          mockUser: MockUser(uid: 'c1', email: 'c@example.com', isEmailVerified: true)));
      day = nepalToday().add(const Duration(days: 2));
      await db.collection('users').doc('c1').set(
          {'name': 'Gita', 'contact': '+9779800000000', 'role': 'customer', 'approvalStatus': 'approved'});
      await db.collection('schedules').doc('b1').set(BarberScheduleModel(barberId: 'b1',
          weeklyHours: {BarberScheduleModel.keyForDate(day): const DayHours(540, 630)}).toMap());
    });

    Future<List<CustomerBookingSlot>> haircutTimes(Map<String, dynamic> data) async {
      await db.collection('shops').doc('b1').set(data);
      return repo.getSlots(barbers: [ShopModel.fromFirestore('b1', data)], serviceIds: ['haircut'],
          serviceMinutes: 30, date: day);
    }

    test('a 45-minute haircut needs two half hours, so fewer times fit', () async {
      expect((await haircutTimes(listing())).map((s) => s.startMinute), [540, 570, 600]);
      final longer = await haircutTimes(listing(durations: {'haircut': 45}));
      expect(longer.map((s) => s.startMinute), [540, 570]);
      expect(longer.first.serviceMinutes, 45);
    });

    test('the booking is saved at the salon\'s time', () async {
      final slot = (await haircutTimes(listing(durations: {'haircut': 45}))).first;
      final id = repo.newBookingId();
      await repo.reserve(CustomerSlotDraft(slot: slot, serviceIds: ['haircut']), bookingId: id);
      final saved = await db.collection('bookings').doc(id).get();
      expect(saved['durationMinutes'], 45);
      expect(saved['blocks'], [18, 19]);
    });

    test('a time change after choosing a slot stops the booking', () async {
      final slot = (await haircutTimes(listing())).first;
      await db.collection('shops').doc('b1').set(listing(durations: {'haircut': 45}));
      await expectLater(
        repo.reserve(CustomerSlotDraft(slot: slot, serviceIds: ['haircut']), bookingId: repo.newBookingId()),
        throwsA(isA<StateError>().having((e) => e.message, 'message', contains('different time'))),
      );
    });
  });

  test('the listing copies the salon\'s times, and drops them when all are standard again', () async {
    final db = FakeFirebaseFirestore();
    final owner = UserModel(id: 'b1', firstName: 'A', lastName: 'B', contact: '', email: 'b@x.com',
        role: 'barber', shopName: 'Style Salon', services: ['haircut'], durations: {'haircut': 45},
        approvalStatus: 'approved');
    await db.collection('users').doc('b1').set(owner.toMap());
    await db.collection('shops').doc('b1').set(listing());
    final shops = ShopRepoImpl(firestore: db);

    await shops.syncProfile(owner);
    expect((await db.collection('shops').doc('b1').get())['durations'], {'haircut': 45});

    final standard = owner.copyWith(durations: {});
    await db.collection('users').doc('b1').set(standard.toMap());
    await shops.syncProfile(standard);
    expect((await db.collection('shops').doc('b1').get()).data()!.containsKey('durations'), isFalse);
  });

  group('what customers see', () {
    ShopModel salon(String id, Map<String, int> durations) => ShopModel.fromFirestore(id, {
          'shopName': 'Shop $id', 'address': 'Boudha', 'acceptingClients': true,
          'services': [for (final s in serviceCatalog) s.id], 'durations': durations,
        });
    CustomerBookingSelection select({String? at}) =>
        CustomerBookingSelection(preferredBarberId: at)..replaceShops([salon('a', {'haircut': 45}), salon('b', {})]);

    test('with any salon, a service shows the shortest to longest time', () {
      final any = select();
      expect(any.serviceMinutes(service('haircut')), (30, 45));
      expect(any.serviceMinutes(service('beard')), (15, 15));
      any.toggleService('haircut');
      expect(any.totalMinutesRange, (30, 45));
      expect(any.totalMinutes, 30);
    });

    test('with a chosen salon, its own times are shown', () {
      final atA = select(at: 'a');
      expect(atA.serviceMinutes(service('haircut')), (45, 45));
      atA.toggleService('haircut');
      atA.toggleService('hair_wash');
      expect(atA.totalMinutesRange, (60, 60));
    });

    test('the 4 hr 30 min limit uses the salon\'s own times', () {
      final long = CustomerBookingSelection(preferredBarberId: 'a')
        ..replaceShops([salon('a', {'colouring': 180, 'facial_treatment': 120})]);
      expect(long.toggleService('colouring'), isTrue);
      expect(long.blockedReason('facial_treatment'), contains('4 hr 30 min'));
      // At standard times (60 + 45 min) the same pair fits.
      expect(serviceLimitMessage([service('colouring'), service('facial_treatment')]), isNull);
    });

    testWidgets('a walk-in uses the salon\'s own times to check it fits', (tester) async {
      tester.view.physicalSize = const Size(360, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: BarberWalkInSheet(
        timeLabel: '10:30', dayLabel: 'Today', freeChairs: 1, totalChairs: 1, freeMinutes: 30,
        services: [service('haircut')], prices: const {}, durations: const {'haircut': 45},
      ))));
      await tester.pumpAndSettle();
      expect(find.text('45 min'), findsWidgets);
      expect(find.textContaining('need 60 min'), findsOneWidget);
      expect(tester.widget<BarberButton>(find.byType(BarberButton)).onPressed, isNull);
    });
  });
}
