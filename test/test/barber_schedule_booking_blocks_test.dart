import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';

void main() {
  test('partial breaks block every half-hour slot touched', () {
    final schedule = BarberScheduleModel(barberId: 'b1', breaks: const [
      ScheduleBreak('mon', 721, 751),
      ScheduleBreak('mon', 750, 780),
      ScheduleBreak('tue', 540, 570),
    ]);
    final map = schedule.blockedBlocksByDay();
    expect(map['mon'], [24, 25]);
    expect(map['tue'], [18]);
    expect(map['sun'], isEmpty);
    expect(schedule.hasCurrentBookingBlocks(schedule.toMap()), isTrue);
  });

  test('all 35 breaks are retained and compressed into unique slots', () {
    final schedule = BarberScheduleModel(barberId: 'b1', breaks: [
      for (int i = 0; i < 35; i++) ScheduleBreak('mon', 720+i, 721+i),
    ]);
    final saved = schedule.toMap();
    expect(saved['breaks'], hasLength(35));
    expect(schedule.blockedBlocksByDay()['mon'], [24, 25]);
    expect(BarberScheduleModel.fromMap('b1', saved)
        .hasCurrentBookingBlocks(saved), isTrue);
  });

  test('legacy and inconsistent maps fail closed', () {
    final schedule = BarberScheduleModel(barberId: 'b1', breaks: const [
      ScheduleBreak('mon', 720, 750),
    ]);
    final legacy = schedule.toMap()..remove('blockedBlocks');
    expect(schedule.hasCurrentBookingBlocks(legacy), isFalse);
    final wrong = schedule.toMap();
    (wrong['blockedBlocks'] as Map)['mon'] = <int>[];
    expect(schedule.hasCurrentBookingBlocks(wrong), isFalse);
  });

  test('invalid break values cannot be published', () {
    final schedule = BarberScheduleModel(barberId: 'b1', breaks: const [
      ScheduleBreak('mon', -1, 30),
    ]);
    expect(schedule.toMap, throwsStateError);
  });
}
