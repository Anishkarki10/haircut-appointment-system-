// US96: the salon sets the public phone customers can call.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/shared/user_model.dart';
import 'package:haircut_appointment_booking_system/screens/barber_shop_phone_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/shop_view_model.dart';
import 'package:provider/provider.dart';

import 'barber_shop_publishing_test.dart' show FakeShopRepo;

UserModel salon({String contact = '+9779800000000'}) => UserModel(
      id: 'b1', firstName: 'Ram', lastName: 'Shrestha', contact: contact, email: 'b1@test.com',
      role: 'barber', shopName: 'Kapal Salon', approvalStatus: UserModel.approvedStatus,
    );

void main() {
  Future<FakeShopRepo> pumpPhone(WidgetTester tester, {String? phone}) async {
    final repo = FakeShopRepo();
    repo.docs['b1'] = {
      'shopName': 'Kapal Salon', 'address': 'Boudha', 'latitude': 27.72, 'longitude': 85.36,
      'acceptingClients': true, 'phone': ?phone,
    };
    final shops = ShopViewModel(shopRepo: repo);
    await shops.loadMyShop('b1');
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: shops,
      child: MaterialApp(home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => BarberShopPhoneScreen(barber: salon()))),
            child: const Text('open'),
          ),
        ),
      )),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('saves a landline with +977 and goes back', (tester) async {
    final repo = await pumpPhone(tester);
    expect(find.text('Hide my number'), findsNothing); // nothing to hide yet

    await tester.enterText(find.byKey(const Key('shop-phone')), '01-4412345');
    await tester.tap(find.text('Save number'));
    await tester.pumpAndSettle();

    expect(repo.docs['b1']!['phone'], '+97714412345');
    expect(find.byType(BarberShopPhoneScreen), findsNothing);
    expect(find.text('Phone number saved'), findsOneWidget);
  });

  testWidgets('a wrong number is not saved', (tester) async {
    final repo = await pumpPhone(tester);
    await tester.enterText(find.byKey(const Key('shop-phone')), '12345');
    await tester.tap(find.text('Save number'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a mobile number or a landline with its area code'), findsOneWidget);
    expect(repo.docs['b1']!.containsKey('phone'), isFalse);
  });

  testWidgets('the account number can be used with one tap', (tester) async {
    final repo = await pumpPhone(tester);
    await tester.tap(find.text('Use my account number (9800000000)'));
    await tester.pump();
    await tester.tap(find.text('Save number'));
    await tester.pumpAndSettle();
    expect(repo.docs['b1']!['phone'], '+9779800000000');
  });

  testWidgets('a saved number shows and can be hidden', (tester) async {
    final repo = await pumpPhone(tester, phone: '+9779812345678');
    expect(find.text('9812345678'), findsOneWidget);

    await tester.tap(find.text('Hide my number'));
    await tester.pumpAndSettle();
    expect(repo.docs['b1']!.containsKey('phone'), isFalse);
    expect(find.text('Phone number hidden'), findsOneWidget);
  });
}
