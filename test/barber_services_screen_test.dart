import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/user_model.dart';
import 'package:haircut_appointment_booking_system/repo/shop_repo.dart';
import 'package:haircut_appointment_booking_system/repo/user_repo.dart';
import 'package:haircut_appointment_booking_system/screens/barber_edit_services.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shop_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/user_view_model.dart';
import 'package:haircut_appointment_booking_system/widgets/shop_model.dart';
import 'package:provider/provider.dart';

// In-memory repos so the screen runs without Firebase.
class FakeUserRepo implements UserRepo {
  final Map<String, UserModel> users = {};
  @override
  Future<UserModel> getUserByID(String id) async => users[id]!;
  @override
  Future<void> editProfile(String id, UserModel model) async => users[id] = model;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeShopRepo implements ShopRepo {
  ShopModel? shop;
  List<String> published = [];
  Map<String, int> publishedPrices = {};
  @override
  Future<ShopModel?> getMyShop(String id) async => shop;
  @override
  Future<void> syncProfile(UserModel b) async {
    published = b.services;
    publishedPrices = b.prices;
    shop?.services = b.services;
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserModel barber(List<String> services, {Map<String, int> prices = const {}}) => UserModel(
      id: 'b1', firstName: 'Ram', lastName: 'Shrestha', contact: '', email: 'b1@test.com',
      role: 'barber', shopName: 'KapalTime Test Shop', services: services, prices: prices,
      approvalStatus: UserModel.approvedStatus,
    );

Future<(FakeUserRepo, FakeShopRepo)> pumpScreen(WidgetTester tester, List<String> services,
    {bool published = true, Map<String, int> prices = const {}}) async {
  tester.view.physicalSize = const Size(360, 3200); // a small phone's width; tall so the whole list is built
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final users = FakeUserRepo()..users['b1'] = barber(services, prices: prices);
  final shops = FakeShopRepo()
    ..shop = published
        ? ShopModel(placeId: 'b1', name: 'KapalTime Test Shop', address: 'Boudha, Kathmandu',
            latitude: 27.72, longitude: 85.36, services: List.of(services))
        : null;
  final userVm = UserViewModel(userRepo: users);
  await userVm.getUserByID('b1');

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: userVm),
      ChangeNotifierProvider(create: (_) => ShopViewModel(shopRepo: shops)),
    ],
    child: const MaterialApp(home: BarberEditServicesScreen()),
  ));
  await tester.pumpAndSettle();
  return (users, shops);
}

void main() {
  testWidgets('shows every catalog service with its price, without overflow', (tester) async {
    await pumpScreen(tester, ['haircut', 'beard']);
    for (final s in serviceCatalog) {
      expect(find.text(s.name), findsOneWidget);
    }
    expect(find.text('2/${serviceCatalog.length}'), findsOneWidget);
    expect(find.text('Rs. 250'), findsWidgets); // starting price = beard
    expect(find.text('Live for customers'), findsOneWidget);
    expect(find.text('Starting price'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ticking a service saves it and updates the listing', (tester) async {
    final (users, shops) = await pumpScreen(tester, ['haircut']);
    await tester.tap(find.text('Hair wash'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.services, containsAll(['haircut', 'hair_wash']));
    expect(shops.published, containsAll(['haircut', 'hair_wash']));
    expect(find.text('Rs. 200'), findsWidgets);
  });

  testWidgets('Select all ticks a whole group in one save', (tester) async {
    final (users, _) = await pumpScreen(tester, []);
    expect(find.text('Tick at least one service so customers can book you.'), findsOneWidget);
    await tester.tap(find.text('Select all').first); // Hair group
    await tester.pumpAndSettle();
    expect(users.users['b1']!.services.toSet(), {'haircut', 'styling', 'colouring', 'hair_wash'});
    expect(find.text('Clear'), findsOneWidget);
  });

  testWidgets('says when the shop is not on the map yet', (tester) async {
    await pumpScreen(tester, ['haircut'], published: false);
    expect(find.text('Not on the map yet'), findsOneWidget);
    expect(find.text('Add location'), findsOneWidget);
  });

  // Tap the price button of one service.
  Future<void> openPrice(WidgetTester tester, String serviceName) async {
    await tester.tap(find.bySemanticsLabel(RegExp('^Change price for $serviceName,')));
    await tester.pumpAndSettle();
  }

  testWidgets('barber sets their own price; listing and starting price follow', (tester) async {
    final (users, shops) = await pumpScreen(tester, ['haircut', 'beard']);
    await openPrice(tester, 'Haircut');
    expect(find.text('Haircut'), findsWidgets);
    expect(find.text('30 min · Standard price Rs. 500'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '800');
    await tester.pump();
    expect(find.text('Rs. 300 more than standard'), findsOneWidget);
    await tester.tap(find.text('Save price'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'haircut': 800});
    expect(shops.publishedPrices, {'haircut': 800});
    expect(find.text('Rs. 800'), findsOneWidget);
    expect(find.text('Standard Rs. 500'), findsOneWidget);
    expect(find.text('Haircut is now Rs. 800'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a cheaper own price becomes the starting price', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut', 'beard']);
    await openPrice(tester, 'Haircut');
    await tester.enterText(find.byType(TextField), '150');
    await tester.pump();
    expect(find.text('Rs. 350 less than standard'), findsOneWidget);
    await tester.tap(find.text('Save price'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'haircut': 150});
    expect(find.text('Rs. 150'), findsNWidgets(2)); // summary + Haircut button
  });

  testWidgets('prices outside Rs. 50 to Rs. 20,000 cannot be saved', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut']);
    await openPrice(tester, 'Haircut');
    FilledButton save() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save price'));
    expect(save().onPressed, isNull); // unchanged
    for (final bad in ['', '0', '49', '20001']) {
      await tester.enterText(find.byType(TextField), bad);
      await tester.pump();
      expect(save().onPressed, isNull, reason: bad);
      expect(find.text('Enter a price from Rs. 50 to Rs. 20,000'), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), '12abc');
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '12');
    expect(users.users['b1']!.prices, isEmpty);
  });

  testWidgets('minus and plus 50 adjust the price', (tester) async {
    final (users, _) = await pumpScreen(tester, ['beard']);
    await openPrice(tester, 'Beard cut and trimming');
    await tester.tap(find.text('+ 50'));
    await tester.tap(find.text('+ 50'));
    await tester.tap(find.text('− 50'));
    await tester.pump();
    await tester.tap(find.text('Save price'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'beard': 300});
  });

  testWidgets('use standard price removes the own price', (tester) async {
    final (users, shops) = await pumpScreen(tester, ['haircut', 'beard'], prices: {'haircut': 800, 'beard': 300});
    expect(find.text('Rs. 800'), findsOneWidget);
    await openPrice(tester, 'Haircut');
    await tester.tap(find.text('Use standard price (Rs. 500)'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'beard': 300});
    expect(shops.publishedPrices, {'beard': 300});
    expect(find.text('Standard Rs. 500'), findsNothing);
  });

  testWidgets('pricing a service not offered yet does not add it', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut']);
    await openPrice(tester, 'Hair colouring');
    expect(find.text("You don't offer this yet. Customers see the price once you tick it."), findsOneWidget);
    await tester.enterText(find.byType(TextField), '2500');
    await tester.pump();
    await tester.tap(find.text('Save price'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'colouring': 2500});
    expect(users.users['b1']!.services, ['haircut']);
  });

  testWidgets('closing the sheet changes nothing; tapping the name still toggles', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut']);
    await openPrice(tester, 'Haircut');
    await tester.enterText(find.byType(TextField), '900');
    await tester.tapAt(const Offset(10, 10)); // tap outside the sheet
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, isEmpty);
    await tester.tap(find.text('Shaving'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.services, ['haircut', 'shaving']);
  });

  testWidgets('largest prices fit on a narrow phone with big text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(tester, [for (final s in serviceCatalog) s.id],
        prices: {for (final s in serviceCatalog) s.id: 20000});
    // The price sheet at its largest price.
    await openPrice(tester, 'Haircut');
    expect(find.text('30 min · Standard price Rs. 500'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    // Scroll through the whole menu so every row is built and laid out.
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });
}
