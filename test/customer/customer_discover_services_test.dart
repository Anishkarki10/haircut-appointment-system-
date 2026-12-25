import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/discover/customer_discover_services.dart';

void main() {
  testWidgets('All services opens the picker and Hair wash selects a service',
      (tester) async {
    bool opened = false;
    List<String> selected = [];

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

    expect(find.byType(DiscoverServiceTile), findsNWidgets(4));
    await tester.tap(find.text('All services'));
    expect(opened, isTrue);

    await tester.tap(find.text('Hair wash'));
    expect(selected, ['hair_wash']);
    expect(tester.takeException(), isNull);
  });
}
