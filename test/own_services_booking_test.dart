import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/customer/customer_service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_appointment.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_booking_selection.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_booking_slot.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_button.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_walk_in_sheet.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_shop_model.dart';

const keratin = CatalogService('custom_a1', 'Keratin treatment', 90, 3500);
const fade = CatalogService('custom_b2', 'Skin fade', 40, 450);
const spa = CatalogService('custom_c3', 'Hair spa', 45, 900);
const tint = CatalogService('custom_d4', 'Beard tint', 20, 300);
const long = CatalogService('custom_e5', 'Bridal package', 180, 9000);

ShopModel shop(String id, List<CatalogService> own, {List<String> shared = const ['haircut', 'beard']}) =>
    ShopModel.fromFirestore(id, {
      'shopName': 'Shop $id', 'address': 'Boudha', 'latitude': 27.72, 'longitude': 85.36,
      'services': [...shared, for (final s in own) s.id],
      'ownServices': ownServicesToMap(own), 'acceptingClients': true,
    });

CustomerSlotDraft draft(ShopModel salon, List<String> ids, {int minutes = 120, int? booked}) => CustomerSlotDraft(
      slot: CustomerBookingSlot(barber: salon, date: DateTime.utc(2027, 1, 2), startMinute: 600, serviceMinutes: minutes),
      serviceIds: ids, bookedMinutes: booked,
    );

void main() {
  CustomerBookingSelection select(List<ShopModel> shops, {String? at, bool sharedOnly = false}) =>
      CustomerBookingSelection(preferredBarberId: at, sharedOnly: sharedOnly)..replaceShops(shops);
  List<String> ids(CustomerBookingSelection s) => [for (final x in s.availableServices) x.id];

  test('own services show only for the chosen salon', () {
    final shops = [shop('a', [keratin]), shop('b', [fade])];
    expect(ids(select(shops)), ['beard', 'haircut']);
    expect(ids(select(shops, at: 'a')), ['beard', 'haircut', 'custom_a1']);
    expect(ids(select(shops, at: 'a', sharedOnly: true)), ['beard', 'haircut']);
  });

  test('a picked own service counts in totals and can still be removed', () {
    final s = select([shop('a', [keratin]), shop('b', [])], at: 'a');
    expect(s.toggleService('haircut'), isTrue);
    expect(s.toggleService('custom_a1'), isTrue);
    expect([s.totalPrice, s.totalMinutes], [4000, 120]);
    expect(s.selectBarber('b'), isFalse);
    expect(s.selectBarber(null), isTrue);
    expect(s.candidateBarbers.single.placeId, 'a');
    expect(ids(s), contains('custom_a1'));
    expect(s.toggleService('custom_a1'), isTrue);
    expect(ids(s), isNot(contains('custom_a1')));
  });

  test('at most three own services and 270 minutes per booking', () {
    final s = select([shop('a', [keratin, fade, spa, tint, long])], at: 'a');
    for (final id in ['custom_b2', 'custom_c3', 'custom_d4']) {
      expect(s.toggleService(id), isTrue);
    }
    expect(s.toggleService('custom_a1'), isFalse);
    expect(s.blockedReason('custom_a1'), contains('up to 3'));
    expect(s.toggleService('haircut'), isTrue);

    s.clearServices();
    s.toggleService('custom_e5');
    expect(s.toggleService('custom_a1'), isTrue); // exactly 270
    expect(s.blockedReason('haircut'), contains('4 hr 30 min'));
    final rules = File('firestore.rules')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');

    expect(
      rules,
      contains('a.blocks.size() <= ${maxBookingMinutes ~/ 30}\n'),
    );

  });

  test('booking again needs the own service to still be offered', () {
    final s = select([shop('a', [keratin])], at: 'a');
    expect(s.prefillServices(['haircut', 'custom_a1']), isNull);
    expect(s.serviceIds, ['haircut', 'custom_a1']);
    expect(s.prefillServices(['custom_gone']), isNotNull);
    expect(s.serviceIds, isEmpty);
  });

  test('a service made longer clears a selection that no longer fits', () {
    final s = select([shop('a', [keratin, long])], at: 'a');
    s.toggleService('custom_a1');
    s.toggleService('custom_e5');
    final notice = s.replaceShops([shop('a', [const CatalogService('custom_a1', 'Keratin', 120, 3500), long])]);
    expect(notice, contains('4 hr 30 min'));
    expect(s.serviceIds, isEmpty);
  });

  test('the booking uses the salon\'s names, prices and lengths', () {
    final d = draft(shop('a', [keratin]), ['custom_a1', 'haircut']);
    expect(d.valid, isTrue);
    expect([d.price, d.minutes], [4000, 120]);
    expect(d.services.map((s) => s.name), ['Haircut', 'Keratin treatment']);
    expect(draft(shop('b', []), ['custom_a1'], minutes: 90).valid, isFalse);
  });

  test('a changed price or length is noticed against an older copy', () {
    final now = shop('a', [const CatalogService('custom_a1', 'Keratin treatment', 60, 4000)]);
    expect([now.priceOf(keratin), now.minutesOf(keratin)], [4000, 60]);
  });

  test('moving a confirmed booking keeps its booked length', () {
    final changed = shop('a', [const CatalogService('custom_a1', 'Keratin treatment', 60, 4000)]);
    expect(draft(changed, ['custom_a1'], minutes: 90).valid, isFalse);
    final move = draft(changed, ['custom_a1'], minutes: 90, booked: 90);
    expect([move.valid, move.minutes], [true, 90]);
  });

  test('a past booking keeps the name it was booked with', () {
    final b = CustomerAppointment.fromMap('x', {
      'customerId': 'c', 'barberId': 'a', 'serviceIds': ['haircut', 'custom_gone'],
      'service': 'Haircut, Old treatment', 'price': 900, 'durationMinutes': 60,
      'startTime': 0, 'endTime': 3600000, 'status': 'completed',
    });
    expect(b.serviceLabel, 'Haircut, Old treatment');
  });

  testWidgets('walk-in form offers own services and stops at three', (tester) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: BarberWalkInSheet(
      timeLabel: '10:30', dayLabel: 'Today', freeChairs: 1, totalChairs: 1, freeMinutes: 480,
      services: [fade, spa, tint, keratin], prices: {},
    ))));
    bool canSave() => tester.widget<BarberButton>(find.byType(BarberButton)).onPressed != null;
    for (final name in ['Skin fade', 'Hair spa', 'Beard tint']) {
      await tester.tap(find.text(name));
      await tester.pump();
    }
    expect(find.text('Rs. 1,650'), findsOneWidget);
    expect(canSave(), isTrue);
    await tester.tap(find.text('Keratin treatment'));
    await tester.pumpAndSettle();
    expect(canSave(), isFalse);
    expect(find.textContaining('Choose up to 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
