// US33: the salon can drag its map pin to the exact spot.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
import 'package:haircut_appointment_booking_system/screens/barber_shop_location_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/shop_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/user_view_model.dart';
import 'package:provider/provider.dart';

import 'barber_services_screen_test.dart' show FakeShopRepo, FakeUserRepo, barber;

void main() {
  Future<void> pumpMap(WidgetTester tester) async {
    // Wide, so the map's attribution fits in the test font.
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shops = FakeShopRepo()
      ..shop = ShopModel(placeId: 'b1', name: 'Test Salon', address: 'Boudha, Kathmandu',
          latitude: 27.72, longitude: 85.36, services: ['haircut']);
    final users = FakeUserRepo()..users['b1'] = barber(['haircut']);
    final userVm = UserViewModel(userRepo: users);
    await userVm.getUserByID('b1');
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: userVm),
        ChangeNotifierProvider(create: (_) => ShopViewModel(shopRepo: shops)),
      ],
      child: MaterialApp(home: BarberShopLocationScreen(barber: barber(['haircut']))),
    ));
    await tester.pumpAndSettle();
  }

  String pinLine(WidgetTester tester) =>
      tester.widget<Text>(find.textContaining('Pin: ')).data!;

  testWidgets('dragging the pin moves it and marks it unsaved', (tester) async {
    await pumpMap(tester);
    expect(pinLine(tester), 'Pin: 27.720000, 85.360000');

    // Drag right and down: east (longitude up) and south (latitude down).
    await tester.drag(find.byKey(const Key('shop-pin')), const Offset(60, 40));
    await tester.pumpAndSettle();
    final moved = RegExp(r'Pin: ([\d.]+), ([\d.]+)').firstMatch(pinLine(tester))!;
    expect(double.parse(moved[1]!), lessThan(27.72));
    expect(double.parse(moved[2]!), greaterThan(85.36));
    expect(pinLine(tester), endsWith('not saved yet'));
  });

  testWidgets('a drag on the map away from the pin does not move the pin', (tester) async {
    await pumpMap(tester);
    final pin = tester.getCenter(find.byKey(const Key('shop-pin')));
    await tester.dragFrom(pin + const Offset(-120, 80), const Offset(60, 40));
    await tester.pumpAndSettle();
    expect(pinLine(tester), 'Pin: 27.720000, 85.360000');
  });
}
