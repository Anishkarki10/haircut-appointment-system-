// Tests the customer discover services behaviour and expected results.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/discover/customer_discover_services.dart';

import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
import 'package:haircut_appointment_booking_system/repo/customer/customer_listing_repo.dart';

void main() {
  // The date comes from the shop document, even when its details changed later.
  test('A shop edit does not change the original listing date', () {
    final dates = CustomerListingRepo.readDates([
      {'document': {
        'name': 'projects/demo/databases/(default)/documents/shops/abc',
        'createTime': '2026-10-10T12:00:00Z',
        'updateTime': '2026-12-20T12:00:00Z',
      }},
      {'readTime': '2026-12-20T12:00:00Z'},
    ]);
    expect(dates, {'abc': DateTime.utc(2026, 10, 10, 12)});
  });

  test('New listings use one calendar month and show newest first', () {
    final shops = [
      for (final id in ['edge', 'older', 'missing', 'future', 'fresh'])
        ShopModel(placeId: id, name: id, address: 'Kapan', latitude: 27, longitude: 85),
    ];
    final latest = CustomerListingRepo.newest(shops, {
      'edge': DateTime.utc(2028, 2, 29, 12),
      'older': DateTime.utc(2028, 2, 29, 11, 59),
      'fresh': DateTime.utc(2028, 3, 29),
      'future': DateTime.utc(2028, 4, 1),
    }, DateTime.utc(2028, 3, 31, 12));
    expect(latest.map((s) => s.placeId), ['fresh', 'edge']);
    expect(shops.first.placeId, 'edge');
  });

  testWidgets('Tapping the active shortcut clears it on a narrow phone', (tester) async {
    List<String> selected = ['haircut'];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(
      width: 280,
      child: DiscoverServices(ids: selected, onOpen: () {}, onChanged: (ids) => selected = ids),
    ))));
    await tester.tap(find.text('Haircut'));
    expect(selected, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('All services opens the picker and Hair wash selects a service',
          (tester) async {
        bool opened = false;
        List<String> selected = [];

        // Build the widget inside the test environment before interacting with it.
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 350,
              child: DiscoverServices(
                ids: const [],
                onOpen: () => opened = true,
                onChanged: (ids) => selected = ids,
              ),
            ),
          ),
        ));

        // Check the result against what this test expects.
        expect(find.byType(DiscoverServiceTile), findsNWidgets(4));
        // Perform the same tap a user would make on the screen.
        await tester.tap(find.text('All services'));
        expect(opened, isTrue);

// Scroll to Hair wash before tapping it on smaller screens.
            await tester.ensureVisible(find.text('Hair wash'));
            await tester.pumpAndSettle();

            await tester.tap(find.text('Hair wash'));
            await tester.pumpAndSettle();

            expect(selected, ['hair_wash']);
        expect(tester.takeException(), isNull);
      });
}