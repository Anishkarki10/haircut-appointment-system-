// Tests the customer discover services behaviour and expected results.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/discover/customer_discover_services.dart';

void main() {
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

    await tester.tap(find.text('Hair wash'));
    expect(selected, ['hair_wash']);
    expect(tester.takeException(), isNull);
  });
}
