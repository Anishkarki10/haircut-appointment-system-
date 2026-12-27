import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/model/shared/user_model.dart';
import 'package:haircut_appointment_booking_system/repo/schedule_repo.dart';
import 'package:haircut_appointment_booking_system/repo/shared/user_repo.dart';
import 'package:haircut_appointment_booking_system/screens/barber_booking_status.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_alerts_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/schedule_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/user_view_model.dart';
import 'package:haircut_appointment_booking_system/utils/barber_date_format.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_button.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'barber_booking_view_model_test.dart' show FakeBookingRepo, FailingWalkInRepo;

// In-memory repos so the Today tab runs without Firebase.
class FakeUserRepo implements UserRepo {
  @override
  Future<UserModel> getUserByID(String id) async => UserModel(
        id: 's1', firstName: 'Ram', lastName: 'Shrestha', contact: '', email: 's1@test.com',
        role: 'barber', shopName: 'Kapal Salon', approvalStatus: UserModel.approvedStatus,
        services: ['haircut', 'beard'], prices: {'haircut': 600},
      );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeScheduleRepo implements ScheduleRepo {
  FakeScheduleRepo({this.barbers = const []});
  final List<SalonBarber> barbers; // named barbers, if any
  @override
  // Open 09:00-18:00 every day, so the tests pass on any weekday.
  Future<BarberScheduleModel?> getSchedule(String barberId) async => BarberScheduleModel(
        barberId: barberId,
        weeklyHours: {
          for (final day in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'])
            day: const DayHours(9 * 60, 18 * 60),
        },
        barbers: barbers,
      );
  @override
  Future<void> saveSchedule(BarberScheduleModel schedule) async {}
}

// Dates in Nepal time, the same way the screen works them out.
DateTime get todayNpt {
  final now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 45));
  return DateTime(now.year, now.month, now.day);
}

String dayKey(int daysFromToday) {
  final t = todayNpt;
  return BarberScheduleModel.dateKey(DateTime(t.year, t.month, t.day + daysFromToday));
}

BarberBookingModel booking(String name, int day, int start, {String status = 'confirmed'}) {
  return BarberBookingModel(
    id: name, barberId: 's1', customerName: name, service: 'Haircut', price: 500,
    date: dayKey(day), startMinute: start, durationMinutes: 30, status: status,
  );
}

Future<FakeBookingRepo> pumpToday(WidgetTester tester, List<BarberBookingModel> bookings,
    {double width = 360, FakeBookingRepo? fake, List<SalonBarber> barbers = const []}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repo = (fake ?? FakeBookingRepo())..saved = bookings;
  final userVm = UserViewModel(userRepo: FakeUserRepo());
  await userVm.getUserByID('s1');

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: userVm),
      ChangeNotifierProvider(create: (_) => ScheduleViewModel(scheduleRepo: FakeScheduleRepo(barbers: barbers))),
      ChangeNotifierProvider(create: (_) => BarberBookingViewModel(bookingRepo: repo)),
      ChangeNotifierProvider(create: (_) => BarberAlertsViewModel(bookingRepo: repo)),
    ],
    child: const MaterialApp(home: BarberBookingStatusScreen()),
  ));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('asks for the next 30 days and shows only booked dates', (tester) async {
    final repo = await pumpToday(tester, [
      booking('Sita', 2, 600),
      booking('Hari', 2, 660),
      booking('Gita', 5, 600, status: 'cancelled'),
    ]);

    expect(repo.askedDates.length, 30);
    expect(repo.askedDates.first, dayKey(0));
    // Today and tomorrow are always there; day 2 has bookings; day 5 only has a cancelled one.
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('TMRW'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r', 2 booked$')), findsOneWidget);
    // Look for the date's own tile: just its number can match a count on the page (e.g. on 1 Jan).
    String tile(int days) => '${formatLongDate(DateTime.parse(dayKey(days)))}, ';
    expect(find.bySemanticsLabel(RegExp('^${tile(2)}')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^${tile(5)}')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a booked date lists only its appointments, no empty slots', (tester) async {
    await pumpToday(tester, [booking('Sita', 2, 600), booking('Hari', 2, 660), booking('Ram', 3, 600)]);

    await tester.tap(find.bySemanticsLabel(RegExp(r', 2 booked$')));
    await tester.pumpAndSettle();

    expect(find.text('Sita'), findsOneWidget);
    expect(find.text('Hari'), findsOneWidget);
    expect(find.text('Ram'), findsNothing);
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('11:00'), findsOneWidget);
    // The old screen listed every empty slot as "1 free".
    expect(find.textContaining(' free'), findsNothing);
    expect(find.text('09:00 – 18:00 · NPT'), findsOneWidget);
    // The first one that day is highlighted.
    expect(find.text('UP NEXT'), findsOneWidget);
  });

  testWidgets('Free shows only the open times of the chosen day', (tester) async {
    await pumpToday(tester, [booking('Sita', 2, 600), booking('Hari', 2, 660)]);
    await tester.tap(find.bySemanticsLabel(RegExp(r', 2 booked$')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Free'));
    await tester.pumpAndSettle();

    // Hours 09:00–18:00 with one barber: 18 slots, 2 booked, 16 free.
    expect(find.text('16'), findsOneWidget);
    for (final time in ['09:00', '09:30', '10:30', '11:30', '17:30']) {
      expect(find.text(time), findsOneWidget);
    }
    expect(find.text('10:00'), findsNothing);
    expect(find.text('11:00'), findsNothing);
    expect(find.text('Free'), findsNWidgets(17)); // 16 chips + the switch
    // Booked customers are hidden while Free is showing.
    expect(find.text('Sita'), findsNothing);

    await tester.tap(find.text('Booked'));
    await tester.pumpAndSettle();
    expect(find.text('Sita'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // Open Free on the day two days from now (it has bookings at 10:00 and 11:00).
  Future<void> openFreeOnDayTwo(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel(RegExp(r', 2 booked$')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Free'));
    await tester.pumpAndSettle();
  }

  testWidgets('tapping a free time adds a walk-in and shows it as booked', (tester) async {
    final repo = await pumpToday(tester, [booking('Sita', 2, 600), booking('Hari', 2, 660)]);
    await openFreeOnDayTwo(tester);

    await tester.tap(find.text('09:00'));
    await tester.pumpAndSettle();
    expect(find.text('ADD WALK-IN'), findsOneWidget);
    // Haircut is ticked first, at the salon's own price.
    expect(find.text('Rs. 600'), findsNWidgets(2)); // the service row and the total
    await tester.enterText(find.byType(TextField).first, 'Ram');
    await tester.tap(find.text('Add walk-in'));
    await tester.pumpAndSettle();

    expect(repo.saved.last.customerName, 'Ram');
    expect(repo.saved.last.startMinute, 540);
    expect(repo.saved.last.date, dayKey(2));
    // Back on Booked, with the new card first.
    expect(find.text('Ram'), findsOneWidget);
    expect(find.text('Walk-in'), findsOneWidget);
    expect(find.text('Ram added at 09:00'), findsOneWidget);
  });

  testWidgets('services that do not fit before the next booking are refused', (tester) async {
    await pumpToday(tester, [booking('Sita', 2, 600), booking('Hari', 2, 660)]);
    await openFreeOnDayTwo(tester);

    // 09:30 is free for only 30 minutes: Sita is at 10:00.
    await tester.tap(find.text('09:30'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beard cut and trimming'));
    await tester.pumpAndSettle();

    expect(find.textContaining('only 30 min are free'), findsOneWidget);
    final button = tester.widget<BarberButton>(find.widgetWithText(BarberButton, 'Add walk-in'));
    expect(button.onPressed, isNull);
  });

  testWidgets('a walk-in that cannot be saved explains why', (tester) async {
    await pumpToday(tester, [booking('Sita', 2, 600), booking('Hari', 2, 660)], fake: FailingWalkInRepo());
    await openFreeOnDayTwo(tester);

    await tester.tap(find.text('09:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add walk-in'));
    await tester.pumpAndSettle();

    expect(find.text('Walk-in not added'), findsOneWidget);
    expect(find.text('That time is no longer free. Pick another time.'), findsOneWidget);
  });

  testWidgets('a day without bookings shows a friendly message', (tester) async {
    await pumpToday(tester, []);

    expect(find.text('No bookings today yet'), findsOneWidget);
    expect(find.text('No bookings in the next 30 days yet.'), findsOneWidget);
  });

  testWidgets('fits on a small phone with many booked days', (tester) async {
    await pumpToday(tester, [
      for (var d = 0; d < 12; d++) booking('Customer with a very long name $d', d, 600 + d * 30),
    ], width: 320);
    expect(tester.takeException(), isNull);

    // Use tomorrow: today has no free times left after closing.
    await tester.tap(find.text('TMRW'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Free'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // The walk-in form fits too.
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    expect(find.text('ADD WALK-IN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // US39: tomorrow can be opened even when nobody has booked it yet.
  testWidgets('switches to tomorrow when it has no bookings', (tester) async {
    await pumpToday(tester, [booking('Sita', 0, 600), booking('Hari', 3, 600)]);
    expect(find.bySemanticsLabel(RegExp(r', None$')), findsOneWidget); // tomorrow, empty

    await tester.tap(find.text('TMRW'));
    await tester.pumpAndSettle();
    expect(find.text('No bookings this day'), findsOneWidget);
    expect(find.text('Sita'), findsNothing);

    // Its free times are there, ready for a walk-in.
    await tester.tap(find.text('Free'));
    await tester.pumpAndSettle();
    expect(find.text('09:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // US72: the bell counts new alerts and opens them.
  testWidgets('the bell shows new alerts and opens the alerts page', (tester) async {
    SharedPreferences.setMockInitialValues({
      'barber_alerts_seen_s1': DateTime.now().subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
    });
    final repo = await pumpToday(tester, []);
    expect(find.bySemanticsLabel('Alerts'), findsOneWidget);

    final sita = booking('Sita', 1, 600)..createdAt = DateTime.now().subtract(const Duration(minutes: 5));
    final hari = booking('Hari', 2, 600)..createdAt = DateTime.now().subtract(const Duration(minutes: 9));
    repo.live.add([sita, hari]);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Alerts, 2 new'), findsOneWidget);
    expect(find.text('2'), findsWidgets);

    await tester.tap(find.bySemanticsLabel('Alerts, 2 new'));
    await tester.pumpAndSettle();
    expect(find.text('New booking'), findsNWidgets(2));

    // Back on Today the badge is gone.
    await tester.tap(find.byTooltip('Go back'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Alerts'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('more than 9 new alerts shows 9+', (tester) async {
    SharedPreferences.setMockInitialValues({
      'barber_alerts_seen_s1': DateTime.now().subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
    });
    final repo = await pumpToday(tester, []);
    repo.live.add([
      for (var i = 0; i < 12; i++)
        booking('C$i', 1, 540 + i * 30)..createdAt = DateTime.now().subtract(Duration(minutes: i + 1)),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('9+'), findsOneWidget);
    expect(find.bySemanticsLabel('Alerts, 12 new'), findsOneWidget);
  });

  // ---- Named barbers on the Today tab ----
  const ram = SalonBarber(chair: 0, name: 'Ram');
  const sita = SalonBarber(chair: 2, name: 'Sita');

  testWidgets('each booking shows its barber', (tester) async {
    await pumpToday(tester, [booking('Gita', 0, 1000)..chair = 2, booking('Hari', 0, 1060)..chair = 5],
        barbers: [ram, sita]);
    expect(find.text('with Sita'), findsOneWidget);
    expect(find.text('with No barber listed'), findsOneWidget); // chair 5 has nobody now
  });

  testWidgets('salons without named barbers show no barber line', (tester) async {
    await pumpToday(tester, [booking('Gita', 0, 1000)]);
    expect(find.textContaining('with '), findsNothing);
  });

  testWidgets('a walk-in can be given to a barber free at that time', (tester) async {
    final repo = await pumpToday(tester, [booking('Gita', 2, 540)..chair = 0, booking('Hari', 2, 660)..chair = 2],
        barbers: [ram, sita]);
    await openFreeOnDayTwo(tester);
    await tester.tap(find.text('09:00'));
    await tester.pumpAndSettle();
    // Ram is busy with Gita at 09:00, so only Sita is offered.
    expect(find.text('Any free'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Sita'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Ram'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sita'));
    await tester.pump();
    await tester.tap(find.text('Add walk-in'));
    await tester.pumpAndSettle();
    expect(repo.saved.last.chair, 2);
    expect(repo.walkInChair, 2);
  });
}
