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
  @override
  Future<ShopModel?> getMyShop(String id) async => shop;
  @override
  Future<void> syncProfile(UserModel b) async {
    published = b.services;
    shop?.services = b.services;
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserModel barber(List<String> services) => UserModel(
      id: 'b1', firstName: 'Ram', lastName: 'Shrestha', contact: '', email: 'b1@test.com',
      role: 'barber', shopName: 'KapalTime Test Shop', services: services,
      approvalStatus: UserModel.approvedStatus,
    );

Future<(FakeUserRepo, FakeShopRepo)> pumpScreen(WidgetTester tester, List<String> services,
    {bool published = true}) async {
  tester.view.physicalSize = const Size(360, 3200); // a small phone's width; tall so the whole list is built
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final users = FakeUserRepo()..users['b1'] = barber(services);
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
    expect(find.text('Sets your starting price'), findsOneWidget);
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
}
