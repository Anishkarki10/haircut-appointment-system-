import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/shop_model.dart';
import 'package:haircut_appointment_booking_system/model/user_model.dart';
import 'package:haircut_appointment_booking_system/screens/barber_profile_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_alerts_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/schedule_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shop_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/theme_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/user_view_model.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_switch.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'barber_booking_status_screen_test.dart' show FakeScheduleRepo;
import 'barber_booking_view_model_test.dart' show FakeBookingRepo;
import 'barber_services_screen_test.dart' show FakeUserRepo, FakeShopRepo;

UserModel owner({String title = '', String about = '', String specialties = ''}) => UserModel(
      id: 'b1', firstName: 'Ram', lastName: 'Shrestha', contact: '', email: 'b1@test.com',
      role: 'barber', shopName: 'Kapal Salon', approvalStatus: UserModel.approvedStatus,
      title: title, about: about, specialties: specialties,
    );

// A shop with or without its photo, at a real address.
ShopModel shop({bool photo = false}) => ShopModel(
      placeId: 'b1', name: 'Kapal Salon', address: 'Boudha, Kathmandu',
      latitude: 27.72, longitude: 85.36, services: ['haircut'],
      shopPhoto: photo ? Uint8List.fromList([1, 2, 3]) : null,
    );

Future<FakeUserRepo> pumpProfile(WidgetTester tester, UserModel user, {ShopModel? myShop, ThemeViewModel? theme}) async {
  tester.view.physicalSize = const Size(390, 2400); // tall so every section is built
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final users = FakeUserRepo()..users['b1'] = user;
  final userVm = UserViewModel(userRepo: users);
  await userVm.getUserByID('b1');
  final bookings = FakeBookingRepo();

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: userVm),
      ChangeNotifierProvider(create: (_) => ShopViewModel(shopRepo: FakeShopRepo()..shop = myShop)),
      ChangeNotifierProvider(create: (_) => ScheduleViewModel(scheduleRepo: FakeScheduleRepo())),
      ChangeNotifierProvider(create: (_) => BarberBookingViewModel(bookingRepo: bookings)),
      ChangeNotifierProvider(create: (_) => BarberAlertsViewModel(bookingRepo: bookings)),
      if (theme != null) ChangeNotifierProvider.value(value: theme),
    ],
    child: const MaterialApp(home: BarberProfileScreen()),
  ));
  await tester.pumpAndSettle();
  return users;
}

void main() {
  // The reviews section reads Firestore, so give it a mocked Firebase app.
  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows the owner card and every section without overflow', (tester) async {
    await pumpProfile(tester, owner(), myShop: shop());

    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('Ram Shrestha'), findsOneWidget);
    expect(find.text('Kapal Salon'), findsOneWidget);
    for (final section in ['Your salon', 'About your work', 'Customer reviews', 'Account']) {
      expect(find.text(section), findsOneWidget);
    }
    expect(find.text('Salon location'), findsOneWidget);
    expect(find.text('Boudha, Kathmandu'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the switch turns accepting new clients off and saves it', (tester) async {
    final users = await pumpProfile(tester, owner(), myShop: shop());
    expect(find.text('Accepting new clients'), findsWidgets);

    await tester.tap(find.byType(BarberSwitch));
    await tester.pumpAndSettle();

    expect(users.users['b1']!.acceptingClients, isFalse);
    expect(find.text('Not accepting new clients'), findsOneWidget);
  });

  testWidgets('the checklist lists only what is missing', (tester) async {
    await pumpProfile(tester, owner(title: 'Senior barber'), myShop: shop());

    expect(find.text('Finish your profile'), findsOneWidget);
    expect(find.text('Add a title, e.g. Senior barber'), findsNothing); // already set
    expect(find.text('Tell customers about your work'), findsOneWidget);
    expect(find.text('Add a salon photo'), findsOneWidget);
    expect(find.text('Pin your salon on the map'), findsNothing); // shop exists
  });

  testWidgets('a complete profile hides the checklist', (tester) async {
    await pumpProfile(
      tester,
      owner(title: 'Senior barber', about: 'Clean fades.', specialties: 'Fades, Beards'),
      myShop: shop(photo: true),
    );

    expect(find.text('Finish your profile'), findsNothing);
    expect(find.text('Clean fades.'), findsOneWidget);
    expect(find.text('Fades'), findsOneWidget);
  });

  testWidgets('a salon not on the map is asked to add its pin', (tester) async {
    await pumpProfile(tester, owner());

    expect(find.text('Add your salon to the map'), findsOneWidget);
    expect(find.text('Pin your salon on the map'), findsOneWidget);
  });

  testWidgets('US96: the salon phone row waits for the map pin', (tester) async {
    await pumpProfile(tester, owner());
    expect(find.text('Add your salon to the map first.'), findsOneWidget);
  });

  testWidgets('US96: the salon phone row asks for a number', (tester) async {
    await pumpProfile(tester, owner(), myShop: shop());
    expect(find.text('Not shown. Add a number customers can call.'), findsOneWidget);
  });

  testWidgets('US96: the salon phone row shows the saved number', (tester) async {
    await pumpProfile(tester, owner(), myShop: shop()..phone = '+9779812345678');
    expect(find.text('+977 9812345678'), findsOneWidget);
  });

  testWidgets('US107: the dark mode switch changes the theme and saves it', (tester) async {
    final theme = ThemeViewModel();
    await pumpProfile(tester, owner(), myShop: shop(), theme: theme);
    expect(find.text('Dark mode'), findsOneWidget);

    await tester.tap(find.byType(BarberSwitch).last); // the first one is Accepting new clients
    await tester.pumpAndSettle();
    expect(theme.isDarkMode, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('dark_mode_enabled'), isTrue);
  });

  testWidgets('US107: no dark mode row without the theme view model', (tester) async {
    await pumpProfile(tester, owner(), myShop: shop());
    expect(find.text('Dark mode'), findsNothing);
  });
}
