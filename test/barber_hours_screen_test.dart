import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/repo/schedule_repo.dart';
import 'package:haircut_appointment_booking_system/screens/barber_hours.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/schedule_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/user_view_model.dart';
import 'package:haircut_appointment_booking_system/widgets/barber_booking_warning.dart';
import 'package:provider/provider.dart';

import 'barber_booking_status_screen_test.dart' show FakeUserRepo;
import 'barber_booking_view_model_test.dart' show FakeBookingRepo;

// Keeps the last saved schedule, like Firestore would.
class SavingScheduleRepo implements ScheduleRepo {
  BarberScheduleModel? saved;
  int saves = 0;
  @override
  Future<BarberScheduleModel?> getSchedule(String barberId) async => saved ??= BarberScheduleModel(
        barberId: barberId,
        weeklyHours: {
          for (final day in BarberScheduleModel.weekdayKeys) day: const DayHours(9 * 60, 18 * 60),
        },
      );
  @override
  Future<void> saveSchedule(BarberScheduleModel schedule) async {
    saves++;
    saved = schedule;
  }
}

// The date picker opens on tomorrow, so "OK" picks tomorrow.
DateTime get tomorrow {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + 1);
}

String get tomorrowKey => BarberScheduleModel.dateKey(tomorrow);

BarberBookingModel booked(String name, String date, int start) => BarberBookingModel(
      id: name, barberId: 's1', customerName: name, service: 'Haircut', price: 500,
      date: date, startMinute: start, durationMinutes: 30, status: 'confirmed',
    );

Future<SavingScheduleRepo> pumpHours(WidgetTester tester, List<BarberBookingModel> bookings) async {
  tester.view.physicalSize = const Size(400, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final schedules = SavingScheduleRepo();
  final userVm = UserViewModel(userRepo: FakeUserRepo());
  await userVm.getUserByID('s1');
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: userVm),
      ChangeNotifierProvider(create: (_) => ScheduleViewModel(scheduleRepo: schedules)),
      ChangeNotifierProvider(create: (_) => BarberBookingViewModel(bookingRepo: FakeBookingRepo()..saved = bookings)),
    ],
    child: const MaterialApp(home: BarberHoursScreen()),
  ));
  await tester.pumpAndSettle();
  return schedules;
}

// Pick tomorrow in the calendar, then tap "Block a day off".
Future<void> blockTomorrow(WidgetTester tester) async {
  await tester.tap(find.text('dd/mm/yyyy').first); // the first box is the day off
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Block a day off'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('blocking a free day saves it straight away', (tester) async {
    final repo = await pumpHours(tester, [booked('Sita', '2099-01-01', 600)]);
    await blockTomorrow(tester);
    expect(find.byType(BarberBookingWarning), findsNothing);
    expect(repo.saved!.daysOff, [tomorrowKey]);
    expect(find.text('Blocked days'), findsOneWidget);
    expect(find.textContaining('· day off'), findsOneWidget);
  });

  testWidgets('blocking a booked day warns first; Go back keeps it open', (tester) async {
    final repo = await pumpHours(tester, [booked('Sita', tomorrowKey, 600), booked('Hari', tomorrowKey, 660)]);
    await blockTomorrow(tester);
    expect(find.text('2 customers are booked'), findsOneWidget);
    expect(find.text('Sita · Haircut'), findsOneWidget);
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(repo.saves, 0);
    expect(find.text('Blocked days'), findsNothing);

    await tester.tap(find.text('Block a day off'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block anyway'));
    await tester.pumpAndSettle();
    expect(repo.saved!.daysOff, [tomorrowKey]);
  });

  testWidgets('cancelled bookings do not trigger the warning', (tester) async {
    final cancelled = booked('Gita', tomorrowKey, 600)..status = 'cancelled';
    final repo = await pumpHours(tester, [cancelled]);
    await blockTomorrow(tester);
    expect(find.byType(BarberBookingWarning), findsNothing);
    expect(repo.saved!.daysOff, [tomorrowKey]);
  });

  testWidgets('a blocked day can be made bookable again', (tester) async {
    final repo = await pumpHours(tester, []);
    await blockTomorrow(tester);
    await tester.tap(find.text('Remove').last);
    await tester.pumpAndSettle();
    expect(repo.saved!.daysOff, isEmpty);
    expect(find.text('Blocked days'), findsNothing);
  });

  testWidgets('the same day cannot be blocked twice', (tester) async {
    final repo = await pumpHours(tester, []);
    await blockTomorrow(tester);
    await blockTomorrow(tester);
    expect(repo.saves, 1);
    expect(find.text('That day is already blocked'), findsOneWidget);
  });

  // ---- US41: daily working hours ----
  String weekdayName() => BarberScheduleModel.weekdayNames[BarberScheduleModel.keyForDate(tomorrow)]!;
  int weekdayIndex() => tomorrow.weekday - 1;
  Finder closeSwitch(String day) =>
      find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Close on $day');

  // Open the edit card for tomorrow's weekday.
  Future<void> editTomorrowsWeekday(WidgetTester tester) async {
    await tester.tap(find.text('Edit').at(weekdayIndex()));
    await tester.pumpAndSettle();
  }

  // Type a time into the time picker's keyboard mode.
  // [current] is the time shown in the box, e.g. '09:00'.
  Future<void> setTime(WidgetTester tester, String current, int hour, int minute) async {
    await tester.tap(find.text(current));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to text input mode'));
    await tester.pumpAndSettle();
    final boxes = find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));
    await tester.enterText(boxes.at(0), '$hour');
    await tester.enterText(boxes.at(1), minute.toString().padLeft(2, '0'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  testWidgets('shorter hours warn about bookings left outside them', (tester) async {
    final repo = await pumpHours(tester, [booked('Early', tomorrowKey, 9 * 60), booked('Midday', tomorrowKey, 12 * 60)]);
    await editTomorrowsWeekday(tester);
    await setTime(tester, '09:00', 10, 0);
    await tester.tap(find.text('Save hours'));
    await tester.pumpAndSettle();
    expect(find.text('1 customer is booked'), findsOneWidget);
    expect(find.text('Early · Haircut'), findsOneWidget);
    expect(find.text('Midday · Haircut'), findsNothing);
    await tester.tap(find.text('Save anyway'));
    await tester.pumpAndSettle();
    final key = BarberScheduleModel.keyForDate(tomorrow);
    expect(repo.saved!.weeklyHours[key]!.open, 10 * 60);
  });

  testWidgets('hours that still fit every booking save without a warning', (tester) async {
    final repo = await pumpHours(tester, [booked('Midday', tomorrowKey, 12 * 60)]);
    await editTomorrowsWeekday(tester);
    await setTime(tester, '18:00', 17, 0);
    await tester.tap(find.text('Save hours'));
    await tester.pumpAndSettle();
    expect(find.byType(BarberBookingWarning), findsNothing);
    expect(repo.saved!.weeklyHours[BarberScheduleModel.keyForDate(tomorrow)]!.close, 17 * 60);
  });

  testWidgets('closing the day in the editor warns; Go back saves nothing', (tester) async {
    final repo = await pumpHours(tester, [booked('Sita', tomorrowKey, 12 * 60)]);
    await editTomorrowsWeekday(tester);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save hours'));
    await tester.pumpAndSettle();
    expect(find.text('Close anyway'), findsOneWidget);
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(repo.saves, 0);
  });

  testWidgets('the quick switch also warns before closing a booked weekday', (tester) async {
    final repo = await pumpHours(tester, [booked('Sita', tomorrowKey, 12 * 60)]);
    await tester.tap(closeSwitch(weekdayName()));
    await tester.pumpAndSettle();
    expect(find.text('1 customer is booked'), findsOneWidget);
    await tester.tap(find.text('Close anyway'));
    await tester.pumpAndSettle();
    expect(repo.saved!.weeklyHours[BarberScheduleModel.keyForDate(tomorrow)], isNull);
    expect(find.text('Closed'), findsOneWidget);
  });

  testWidgets('bookings on other weekdays do not count', (tester) async {
    final otherDay = DateTime(tomorrow.year, tomorrow.month, tomorrow.day + 1);
    await pumpHours(tester, [booked('Sita', BarberScheduleModel.dateKey(otherDay), 12 * 60)]);
    await tester.tap(closeSwitch(weekdayName()));
    await tester.pumpAndSettle();
    expect(find.byType(BarberBookingWarning), findsNothing);
  });
}
