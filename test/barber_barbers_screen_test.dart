import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/screens/barber_barbers_screen.dart';
import 'package:haircut_appointment_booking_system/screens/barber_hours.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/schedule_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/user_view_model.dart';
import 'package:provider/provider.dart';

import 'barber_booking_status_screen_test.dart' show FakeUserRepo;
import 'barber_booking_view_model_test.dart' show FakeBookingRepo;
import 'barber_hours_screen_test.dart' show SavingScheduleRepo, tomorrow, tomorrowKey;

BarberScheduleModel withBarbers(List<SalonBarber> barbers) => BarberScheduleModel(
      barberId: 's1',
      weeklyHours: {for (final d in BarberScheduleModel.weekdayKeys) d: const DayHours(9 * 60, 18 * 60)},
      teamSize: 2,
      barbers: barbers,
    );

BarberBookingModel bookedWith(String name, int chair, String date) => BarberBookingModel(
      id: name, barberId: 's1', customerId: 'c-$name', customerName: name, service: 'Haircut',
      price: 500, date: date, startMinute: 600, durationMinutes: 30, status: 'confirmed', chair: chair,
    );

Future<SavingScheduleRepo> pumpBarbers(WidgetTester tester,
    {List<SalonBarber> barbers = const [], List<BarberBookingModel> bookings = const [], Widget? screen}) async {
  tester.view.physicalSize = const Size(400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final schedules = SavingScheduleRepo()..saved = withBarbers(barbers);
  final userVm = UserViewModel(userRepo: FakeUserRepo());
  await userVm.getUserByID('s1');
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: userVm),
      ChangeNotifierProvider(create: (_) => ScheduleViewModel(scheduleRepo: schedules)),
      ChangeNotifierProvider(create: (_) => BarberBookingViewModel(bookingRepo: FakeBookingRepo()..saved = bookings)),
    ],
    child: MaterialApp(home: screen ?? const BarberBarbersScreen()),
  ));
  await tester.pumpAndSettle();
  return schedules;
}

Future<void> typeName(WidgetTester tester, String name) async {
  await tester.enterText(find.byKey(const Key('barber-name')), name);
  await tester.pump();
}

String get tomorrowShort =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][tomorrow.weekday - 1];

void main() {
  testWidgets('a salon adds its first barber', (tester) async {
    final repo = await pumpBarbers(tester);
    expect(find.textContaining('Right now customers book any of your 2 chairs'), findsOneWidget);
    await tester.tap(find.text('Add your first barber'));
    await tester.pumpAndSettle();
    await typeName(tester, '  Ram   Karki ');
    await tester.tap(find.text('Add barber').last);
    await tester.pumpAndSettle();

    expect(repo.saved!.barbers.single.name, 'Ram Karki');
    expect(repo.saved!.barbers.single.chair, 0);
    expect(find.text('Ram Karki'), findsOneWidget);
    expect(find.text('Works every day'), findsOneWidget);
    expect(find.text('Ram Karki added'), findsOneWidget);
  });

  testWidgets('a name is needed, and two barbers cannot share one', (tester) async {
    final repo = await pumpBarbers(tester, barbers: [const SalonBarber(chair: 0, name: 'Ram')]);
    await tester.tap(find.text('Add barber'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add barber').last);
    await tester.pumpAndSettle();
    expect(find.text("Enter the barber's name"), findsOneWidget);
    await typeName(tester, 'ram');
    await tester.tap(find.text('Add barber').last);
    await tester.pumpAndSettle();
    expect(find.text('You already have a barber called ram'), findsOneWidget);
    expect(repo.saves, 0);

    await typeName(tester, 'Sita');
    await tester.tap(find.text('Add barber').last);
    await tester.pumpAndSettle();
    expect(repo.saved!.barbers.map((b) => '${b.chair} ${b.name}'), ['0 Ram', '1 Sita']);
  });

  testWidgets('weekly days off are saved and shown', (tester) async {
    final repo = await pumpBarbers(tester, barbers: [const SalonBarber(chair: 0, name: 'Ram')]);
    await tester.tap(find.text('Ram'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sat'));
    await tester.tap(find.text('Sun'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(repo.saved!.barbers.single.offDays, ['sat', 'sun']);
    expect(find.text('Off Sat, Sun'), findsOneWidget);
  });

  testWidgets('a day off that has a booking with that barber warns first', (tester) async {
    final repo = await pumpBarbers(tester,
        barbers: [const SalonBarber(chair: 0, name: 'Ram'), const SalonBarber(chair: 1, name: 'Sita')],
        bookings: [bookedWith('Gita', 0, tomorrowKey), bookedWith('Hari', 1, tomorrowKey)]);
    await tester.tap(find.text('Ram'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tomorrowShort));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    // Only Ram's customer, not Sita's.
    expect(find.text('1 customer is booked'), findsOneWidget);
    expect(find.text('Gita · Haircut'), findsOneWidget);
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(repo.saves, 0);
  });

  testWidgets('removing a booked barber warns, then removes', (tester) async {
    final repo = await pumpBarbers(tester,
        barbers: [const SalonBarber(chair: 0, name: 'Ram'), const SalonBarber(chair: 1, name: 'Sita')],
        bookings: [bookedWith('Hari', 1, tomorrowKey)]);
    await tester.tap(find.text('Sita'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('1 customer is booked'), findsOneWidget);
    await tester.tap(find.text('Remove anyway'));
    await tester.pumpAndSettle();
    expect(repo.saved!.barbers.map((b) => b.name), ['Ram']);
    expect(find.text('Sita removed'), findsOneWidget);
  });

  testWidgets('ten barbers is the most', (tester) async {
    await pumpBarbers(tester, barbers: [for (var i = 0; i < 10; i++) SalonBarber(chair: i, name: 'Barber $i')]);
    expect(find.text('Add barber'), findsNothing);
    expect(find.textContaining('the most barbers a salon can list'), findsOneWidget);
  });

  testWidgets('the Hours tab follows the named barbers', (tester) async {
    await pumpBarbers(tester,
        barbers: [const SalonBarber(chair: 0, name: 'Ram'), const SalonBarber(chair: 1, name: 'Sita', offDays: ['sun'])],
        screen: const BarberHoursScreen());
    expect(find.text('2 barbers'), findsWidgets);
    expect(find.text('Ram, Sita'), findsOneWidget);
    expect(find.text('Staff changes'), findsNothing);
    expect(find.text('Barbers available'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
