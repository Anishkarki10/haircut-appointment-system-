import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/shared/service_catalog.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/model/shared/booking_slot.dart';
import 'package:haircut_appointment_booking_system/model/shared/user_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';
import 'package:haircut_appointment_booking_system/repo/shared/shop_repo.dart';
import 'package:haircut_appointment_booking_system/repo/shared/user_repo.dart';
import 'package:haircut_appointment_booking_system/screens/barber_edit_services.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/shop_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/user_view_model.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_button.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_menu_preview_sheet.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';
import 'package:provider/provider.dart';

import 'barber_booking_view_model_test.dart' show FakeBookingRepo;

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
  Map<String, int> publishedDurations = {};
  List<CatalogService> publishedOwn = [];
  @override
  Future<ShopModel?> getMyShop(String id) async => shop;
  @override
  Future<void> syncProfile(UserModel b) async {
    published = b.services;
    publishedPrices = b.prices;
    publishedDurations = b.durations;
    publishedOwn = b.ownServices;
    shop?.services = b.services;
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserModel barber(List<String> services,
        {Map<String, int> prices = const {}, List<CatalogService> own = const [],
        Map<String, int> durations = const {}}) => UserModel(
      id: 'b1', firstName: 'Ram', lastName: 'Shrestha', contact: '', email: 'b1@test.com',
      role: 'barber', shopName: 'KapalTime Test Shop', services: services, prices: prices, ownServices: own,
      durations: durations, approvalStatus: UserModel.approvedStatus,
    );

Future<(FakeUserRepo, FakeShopRepo)> pumpScreen(WidgetTester tester, List<String> services,
    {bool published = true, Map<String, int> prices = const {}, List<CatalogService> own = const [],
    Map<String, int> durations = const {}, List<BarberBookingModel> bookings = const []}) async {
  tester.view.physicalSize = const Size(360, 3200); // a small phone's width; tall so the whole list is built
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final users = FakeUserRepo()..users['b1'] = barber(services, prices: prices, own: own, durations: durations);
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
      ChangeNotifierProvider(create: (_) => BarberBookingViewModel(bookingRepo: FakeBookingRepo()..saved = bookings)),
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
    expect(find.text('Haircut'), findsOneWidget);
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
    await tester.tap(find.bySemanticsLabel(RegExp('^Change price or time for $serviceName,')));
    await tester.pumpAndSettle();
  }

  testWidgets('barber sets their own price; listing and starting price follow', (tester) async {
    final (users, shops) = await pumpScreen(tester, ['haircut', 'beard']);
    await openPrice(tester, 'Haircut');
    expect(find.text('Haircut'), findsWidgets);
    expect(find.text('Standard Rs. 500 · 30 min'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('price-field')), '800');
    await tester.pump();
    expect(find.text('Rs. 300 more than standard'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'haircut': 800});
    expect(shops.publishedPrices, {'haircut': 800});
    expect(find.text('Rs. 800'), findsOneWidget);
    expect(find.text('Standard Rs. 500'), findsOneWidget);
    expect(find.text('Your price'), findsOneWidget);
    expect(find.text('Haircut is now Rs. 800'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a cheaper own price becomes the starting price', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut', 'beard']);
    await openPrice(tester, 'Haircut');
    await tester.enterText(find.byKey(const Key('price-field')), '150');
    await tester.pump();
    expect(find.text('Rs. 350 less than standard'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'haircut': 150});
    expect(find.text('Rs. 150'), findsNWidgets(2)); // summary + Haircut button
  });

  testWidgets('prices outside Rs. 50 to Rs. 20,000 cannot be saved', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut']);
    await openPrice(tester, 'Haircut');
    FilledButton save() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'));
    expect(save().onPressed, isNull); // unchanged
    for (final bad in ['', '0', '49', '20001']) {
      await tester.enterText(find.byKey(const Key('price-field')), bad);
      await tester.pump();
      expect(save().onPressed, isNull, reason: bad);
      expect(find.text('Enter a price from Rs. 50 to Rs. 20,000'), findsOneWidget);
    }
    await tester.enterText(find.byKey(const Key('price-field')), '12abc');
    await tester.pump();
    expect(tester.widget<TextField>(find.byKey(const Key('price-field'))).controller!.text, '12');
    expect(users.users['b1']!.prices, isEmpty);
  });

  testWidgets('minus and plus 50 adjust the price', (tester) async {
    final (users, _) = await pumpScreen(tester, ['beard']);
    await openPrice(tester, 'Beard cut and trimming');
    await tester.tap(find.text('+ 50'));
    await tester.tap(find.text('+ 50'));
    await tester.tap(find.text('− 50'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'beard': 300});
  });

  testWidgets('use standard price removes the own price', (tester) async {
    final (users, shops) = await pumpScreen(tester, ['haircut', 'beard'], prices: {'haircut': 800, 'beard': 300});
    expect(find.text('Rs. 800'), findsOneWidget);
    await openPrice(tester, 'Haircut');
    await tester.tap(find.text('Use standard (Rs. 500 · 30 min)'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'beard': 300});
    expect(shops.publishedPrices, {'beard': 300});
    expect(find.text('Standard Rs. 500'), findsNothing);
    expect(find.text('Standard Rs. 250'), findsOneWidget); // beard keeps its own price
  });

  testWidgets('pricing a service not offered yet does not add it', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut']);
    await openPrice(tester, 'Hair colouring');
    expect(find.text("You don't offer this yet. Customers see the price once you tick it."), findsOneWidget);
    await tester.enterText(find.byKey(const Key('price-field')), '2500');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'colouring': 2500});
    expect(users.users['b1']!.services, ['haircut']);
  });

  testWidgets('closing the sheet changes nothing; tapping the name still toggles', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut']);
    await openPrice(tester, 'Haircut');
    await tester.enterText(find.byKey(const Key('price-field')), '900');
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
    expect(find.text('Standard Rs. 500 · 30 min'), findsOneWidget);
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

  // ---- US74: the salon's own time per service ----
  Future<void> tapTimes(WidgetTester tester, String label, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.text(label));
      await tester.pump();
    }
  }

  String sheetMinutes(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('minutes-value'))).data!;

  testWidgets('a salon makes a haircut take 45 minutes', (tester) async {
    final (users, shops) = await pumpScreen(tester, ['haircut', 'beard']);
    await openPrice(tester, 'Haircut');
    expect(sheetMinutes(tester), '30 min');
    await tapTimes(tester, '+ 5', 3);
    expect(sheetMinutes(tester), '45 min');
    expect(find.text('15 min longer than standard'), findsOneWidget);
    expect(find.textContaining('Booked appointments keep theirs'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.durations, {'haircut': 45});
    expect(users.users['b1']!.prices, isEmpty);
    expect(shops.publishedDurations, {'haircut': 45});
    expect(find.text('Haircut now takes 45 min'), findsOneWidget);
    expect(find.text('Standard 30 min'), findsOneWidget); // under Haircut's new 45 min
  });

  testWidgets('time stays between 5 and 180 minutes, and standard resets both', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut'],
        prices: {'haircut': 800}, durations: {'haircut': 180});
    await openPrice(tester, 'Haircut');
    await tapTimes(tester, '+ 5', 1);
    expect(sheetMinutes(tester), '180 min');
    await tester.tap(find.text('Use standard (Rs. 500 · 30 min)'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.durations, isEmpty);
    expect(users.users['b1']!.prices, isEmpty);

    await openPrice(tester, 'Haircut');
    await tapTimes(tester, '− 5', 6);
    expect(sheetMinutes(tester), '5 min');
    expect(find.text('25 min shorter than standard'), findsOneWidget);
  });

  testWidgets('price and time change together in one save', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut']);
    await openPrice(tester, 'Haircut');
    await tester.enterText(find.byKey(const Key('price-field')), '700');
    await tapTimes(tester, '+ 5', 2);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.prices, {'haircut': 700});
    expect(users.users['b1']!.durations, {'haircut': 40});
    expect(find.text('Haircut is now Rs. 700 · 40 min'), findsOneWidget);
  });

  testWidgets('the price and time sheet fits a small phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(tester, ['haircut']);
    await openPrice(tester, 'Haircut');
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Save'), 100,
        scrollable: find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).first);
    expect(find.text('Save'), findsOneWidget);
  });

  // ---- Services the salon adds itself ----
  const keratin = CatalogService('custom_a1', 'Keratin treatment', 90, 3500);

  Future<void> fill(WidgetTester tester, {String? name, String? minutes, String? price}) async {
    if (name != null) await tester.enterText(find.byKey(const Key('service-name')), name);
    if (minutes != null) await tester.enterText(find.byKey(const Key('service-minutes')), minutes);
    if (price != null) await tester.enterText(find.byKey(const Key('service-price')), price);
    await tester.pump();
  }

  // The form's button, not the one on the tab behind it.
  Finder formButton(String label) => find.widgetWithText(BarberButton, label).last;
  bool canSave(WidgetTester tester, String label) =>
      tester.widget<BarberButton>(formButton(label)).onPressed != null;

  Future<void> openEdit(WidgetTester tester, String name) async {
    await tester.tap(find.bySemanticsLabel(RegExp('^Edit $name,')));
    await tester.pumpAndSettle();
  }

  testWidgets('salon adds its own service and offers it straight away', (tester) async {
    final (users, shops) = await pumpScreen(tester, ['haircut']);
    await tester.tap(find.text('Add service'));
    await tester.pumpAndSettle();
    expect(canSave(tester, 'Add service'), isFalse);
    await fill(tester, name: '  Skin fade ', price: '450');
    await tester.tap(find.byTooltip('45 minutes'));
    await tester.pump();
    await tester.tap(formButton('Add service'));
    await tester.pumpAndSettle();

    final saved = users.users['b1']!;
    final own = saved.ownServices.single;
    expect([own.name, own.minutes, own.price], ['Skin fade', 45, 450]);
    expect(saved.services, ['haircut', own.id]);
    expect(shops.publishedOwn.single.id, own.id);
    expect(find.text('Skin fade added'), findsOneWidget);
    expect(find.text('2/${serviceCatalog.length + 1}'), findsOneWidget);
    expect(find.text('Rs. 450'), findsNWidgets(2)); // starting price + its button
    expect(tester.takeException(), isNull);
  });

  testWidgets('the form refuses bad values and names already used', (tester) async {
    await pumpScreen(tester, ['haircut'], own: [keratin]);
    await tester.tap(find.text('Add service'));
    await tester.pumpAndSettle();
    await fill(tester, name: 'Skin fade', minutes: '45', price: '450');
    expect(canSave(tester, 'Add service'), isTrue);
    for (final bad in ['', '4', '181']) {
      await fill(tester, minutes: bad);
      expect(canSave(tester, 'Add service'), isFalse, reason: 'minutes $bad');
    }
    await fill(tester, minutes: '45');
    for (final bad in ['', '49', '20001']) {
      await fill(tester, price: bad);
      expect(canSave(tester, 'Add service'), isFalse, reason: 'price $bad');
    }
    await fill(tester, price: '450');
    for (final bad in ['   ', 'haircut', 'KERATIN treatment']) {
      await fill(tester, name: bad);
      expect(canSave(tester, 'Add service'), isFalse, reason: 'name $bad');
    }
    await fill(tester, name: 'Cut|shave');
    expect(find.text('Cutshave'), findsOneWidget);
    await fill(tester, name: 'x' * 41);
    expect(find.text('Cutshave'), findsOneWidget); // too long, so not accepted
  });

  testWidgets('editing keeps the id and whether it is offered', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut'], own: [keratin]);
    await openEdit(tester, 'Keratin treatment');
    expect(canSave(tester, 'Save'), isFalse); // nothing changed yet
    await fill(tester, price: '4000');
    await tester.tap(formButton('Save'));
    await tester.pumpAndSettle();
    final saved = users.users['b1']!;
    expect([saved.ownServices.single.id, saved.ownServices.single.price], ['custom_a1', 4000]);
    expect(saved.services, ['haircut']);
    expect(saved.prices, isEmpty);
  });

  testWidgets('deleting asks first, then removes it from the menu', (tester) async {
    final (users, shops) = await pumpScreen(tester, ['haircut', 'custom_a1'], own: [keratin]);
    await openEdit(tester, 'Keratin treatment');
    await tester.tap(formButton('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.ownServices, hasLength(1));
    await tester.tap(formButton('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.ownServices, isEmpty);
    expect(users.users['b1']!.services, ['haircut']);
    expect(shops.published, ['haircut']);
    expect(find.text('Keratin treatment'), findsNothing);
  });

  testWidgets('own services can be ticked on and off', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut'], own: [keratin]);
    await tester.tap(find.text('Keratin treatment'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.services, ['haircut', 'custom_a1']);
    await tester.tap(find.text('Keratin treatment'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.services, ['haircut']);
    expect(users.users['b1']!.ownServices, hasLength(1));
  });

  testWidgets('twenty is the most; a long list and the form fit a small phone', (tester) async {
    final own = [for (var i = 10; i < 30; i++) CatalogService('custom_$i', '$i ${'Long name ' * 3}', 180, 20000)];
    await pumpScreen(tester, [for (final s in own) s.id], own: own);
    final list = find.byType(Scrollable).first;
    final add = find.widgetWithText(BarberButton, 'Add service');
    await tester.scrollUntilVisible(add, 500, scrollable: list);
    expect(tester.widget<BarberButton>(add).onPressed, isNull);
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    final row = find.bySemanticsLabel(RegExp('^Edit 10 Long'));
    await tester.scrollUntilVisible(row, -150, scrollable: list, maxScrolls: 200);
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 250); // keyboard opens
    await tester.pumpAndSettle();
    expect(find.text('Edit service'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ---- Search and filter ----
  testWidgets('search finds services by any word, in any case', (tester) async {
    await pumpScreen(tester, ['haircut'], own: [keratin]);
    await tester.enterText(find.byKey(const Key('service-search')), 'HAIR');
    await tester.pump();
    for (final name in ['Haircut', 'Hair colouring', 'Hair styling', 'Hair wash']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Shaving'), findsNothing);
    expect(find.text('Keratin treatment'), findsNothing);
    expect(find.text('BEARD & SHAVE'), findsNothing); // empty group hidden
    expect(find.text('Select all'), findsNothing);

    await tester.enterText(find.byKey(const Key('service-search')), 'treat ker');
    await tester.pump();
    expect(find.text('Keratin treatment'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('Shaving'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chips show offered or not offered services, with counts', (tester) async {
    await pumpScreen(tester, ['haircut', 'beard', 'custom_a1'], own: [keratin]);
    final total = serviceCatalog.length + 1;
    expect(find.text('All $total'), findsOneWidget);
    await tester.tap(find.text('Offered 3'));
    await tester.pump();
    expect(find.text('Haircut'), findsOneWidget);
    expect(find.text('Keratin treatment'), findsOneWidget);
    expect(find.text('Shaving'), findsNothing);
    expect(find.text('Add service'), findsNothing);

    await tester.tap(find.text('Not offered ${total - 3}'));
    await tester.pump();
    expect(find.text('Haircut'), findsNothing);
    expect(find.text('Shaving'), findsOneWidget);
  });

  testWidgets('no matches offers to show all or add the service', (tester) async {
    await pumpScreen(tester, ['haircut']);
    await tester.enterText(find.byKey(const Key('service-search')), 'nail art');
    await tester.pump();
    expect(find.text('No services match "nail art"'), findsOneWidget);
    await tester.tap(find.text('Add service'));
    await tester.pumpAndSettle();
    expect(find.text('Add a service'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show all'));
    await tester.pump();
    expect(find.text('Haircut'), findsOneWidget);
    expect(find.textContaining('No services match'), findsNothing);
  });

  // ---- Folding groups ----
  testWidgets('tapping a group title folds it shut and open again', (tester) async {
    await pumpScreen(tester, ['haircut', 'styling']);
    final hair = find.bySemanticsLabel(RegExp('^Hair, 2 of 4 offered'));
    expect(hair, findsOneWidget);
    await tester.tap(hair);
    await tester.pumpAndSettle();
    expect(find.text('Haircut'), findsNothing);
    expect(find.text('Select all'), findsNWidgets(2)); // Beard and Face still open; Hair's is hidden
    expect(find.text('Shaving'), findsOneWidget);

    await tester.tap(hair);
    await tester.pumpAndSettle();
    expect(find.text('Haircut'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('searching opens folded groups; clearing folds them again', (tester) async {
    await pumpScreen(tester, ['haircut']);
    await tester.tap(find.bySemanticsLabel(RegExp('^Hair, 1 of 4 offered')));
    await tester.pumpAndSettle();
    expect(find.text('Hair wash'), findsNothing);
    await tester.enterText(find.byKey(const Key('service-search')), 'wash');
    await tester.pump();
    expect(find.text('Hair wash'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('Hair wash'), findsNothing);
  });

  testWidgets('folding Your services hides the Add button too', (tester) async {
    await pumpScreen(tester, ['haircut'], own: [keratin]);
    await tester.tap(find.bySemanticsLabel(RegExp('^Your services, 0 of 1 offered')));
    await tester.pumpAndSettle();
    expect(find.text('Keratin treatment'), findsNothing);
    expect(find.text('Add service'), findsNothing);
  });

  // ---- Customer preview ----
  Future<void> openPreview(WidgetTester tester) async {
    await tester.tap(find.text('See what customers see'));
    await tester.pumpAndSettle();
  }

  testWidgets('preview lists only offered services at the salon\'s prices', (tester) async {
    await pumpScreen(tester, ['haircut', 'custom_a1'], prices: {'haircut': 800}, own: [keratin]);
    await openPreview(tester);
    expect(find.text('CUSTOMER VIEW'), findsOneWidget);
    expect(find.text('Haircut · Rs. 800'), findsOneWidget);
    expect(find.text('2 offered'), findsOneWidget);
    expect(find.text('Rs. 3,500'), findsWidgets);
    expect(find.text('90 min'), findsWidgets);
    expect(find.textContaining('Add your salon location'), findsNothing);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('CUSTOMER VIEW'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('preview shows the salon\'s own time for a service', (tester) async {
    await pumpScreen(tester, ['haircut'], durations: {'haircut': 40});
    await openPreview(tester);
    final inSheet = find.descendant(of: find.byType(BarberMenuPreviewSheet), matching: find.text('40 min'));
    expect(inSheet, findsOneWidget);
  });

  testWidgets('preview warns when customers cannot see the menu yet', (tester) async {
    await pumpScreen(tester, [], published: false);
    await openPreview(tester);
    expect(find.text('This shop has not published any services yet.'), findsOneWidget);
    expect(find.text("Customers can't find you until you add your salon location."), findsOneWidget);
  });

  testWidgets('preview mentions the three-per-booking limit when it matters', (tester) async {
    final own = [for (var i = 1; i <= 4; i++) CatalogService('custom_$i', 'Treatment $i', 30, 500)];
    await pumpScreen(tester, [for (final s in own) s.id], own: own);
    await openPreview(tester);
    expect(find.textContaining('up to 3 of your own services'), findsOneWidget);
  });

  // ---- US73: removing a service customers have booked ----
  // 45 days ahead: past the first 30 dates, so the later lookup is checked too.
  BarberBookingModel bookedFor(String id, {int days = 45, String status = 'confirmed'}) => BarberBookingModel(
        id: 'bk$id', barberId: 'b1', customerName: 'Sita', service: id, serviceIds: [id], price: 500,
        date: BarberScheduleModel.dateKey(nepalToday().add(Duration(days: days))),
        startMinute: 600, durationMinutes: 30, status: status,
      );

  testWidgets('stopping a booked service asks first', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut', 'beard'], bookings: [bookedFor('haircut')]);
    await tester.tap(find.text('Haircut'));
    await tester.pumpAndSettle();
    expect(find.text('1 customer is booked'), findsOneWidget);
    expect(find.textContaining("you'll still need to do it"), findsOneWidget);
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.services, ['haircut', 'beard']);

    await tester.tap(find.text('Haircut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop anyway'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.services, ['beard']);
  });

  testWidgets('services nobody booked stop without asking; cancelled bookings do not count', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut', 'beard'],
        bookings: [bookedFor('haircut', status: 'cancelled'), bookedFor('beard', days: 80)]);
    await tester.tap(find.text('Haircut'));
    await tester.pumpAndSettle();
    expect(find.text('1 customer is booked'), findsNothing);
    expect(users.users['b1']!.services, ['beard']);
  });

  testWidgets('deleting a booked own service asks first', (tester) async {
    final (users, _) = await pumpScreen(tester, ['haircut', 'custom_a1'], own: [keratin],
        bookings: [bookedFor('custom_a1', days: 1)]);
    await openEdit(tester, 'Keratin treatment');
    await tester.tap(formButton('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('1 customer is booked'), findsOneWidget);
    await tester.tap(find.text('Delete anyway'));
    await tester.pumpAndSettle();
    expect(users.users['b1']!.ownServices, isEmpty);
  });
}
