import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_booking_model.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/repo/schedule_repo.dart';
import 'package:haircut_appointment_booking_system/screens/barber_hours.dart';
import 'package:haircut_appointment_booking_system/viewmodel/barber_booking_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/schedule_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/user_view_model.dart';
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
    expect(find.byType(AlertDialog), findsNothing);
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
    expect(find.byType(AlertDialog), findsNothing);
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
}
