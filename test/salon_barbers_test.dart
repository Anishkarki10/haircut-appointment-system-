// Named barbers: each has a chair and their own days off.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/barber_schedule_model.dart';
import 'package:haircut_appointment_booking_system/model/shared/booking_slot.dart';
import 'package:haircut_appointment_booking_system/model/shared/shop_model.dart';

final monday = DateTime(2099, 1, 5); // a Monday
final sunday = DateTime(2099, 1, 4);

BarberScheduleModel salon(List<SalonBarber> barbers) => BarberScheduleModel(
      barberId: 's1',
      weeklyHours: {for (final d in BarberScheduleModel.weekdayKeys) d: const DayHours(9 * 60, 18 * 60)},
      teamSize: 4,
      barbers: barbers,
    );

const ram = SalonBarber(chair: 0, name: 'Ram');
const sita = SalonBarber(chair: 2, name: 'Sita', offDays: ['sun']);
const hari = SalonBarber(chair: 3, name: 'Hari', offDates: ['2099-01-05']);

void main() {
  test('without named barbers, the team size still decides the chairs', () {
    final s = salon([]);
    expect(s.hasNamedBarbers, isFalse);
    expect(s.chairsOn(monday), [0, 1, 2, 3]);
    expect(s.barbersOn(monday), 4);
  });

  test('named barbers work unless it is their day off', () {
    final s = salon([ram, sita, hari]);
    expect(s.chairsOn(monday), [0, 2]); // Hari is off on 5 Jan
    expect(s.chairsOn(sunday), [0, 3]); // Sita is off on Sundays
    expect(s.barbersOn(monday), 2);
    expect(s.barbersOnWeekday('sun'), 2);
    expect(s.barberOnChair(2)!.name, 'Sita');
    expect(s.barberOnChair(1), isNull);
    expect(s.freeChair, 1);
  });

  test('a closed or blocked day has no chairs', () {
    final s = salon([ram]).copyWith(daysOff: ['2099-01-05']);
    expect(s.chairsOn(monday), isEmpty);
  });

  test('barbers are saved as three text maps and read back', () {
    final map = salon([ram, sita, hari]).toMap();
    expect(map['staff'], {
      'names': {'0': 'Ram', '2': 'Sita', '3': 'Hari'},
      'offDays': {'0': '', '2': 'sun', '3': ''},
      'offDates': {'0': '', '2': '', '3': '2099-01-05'},
    });
    final back = BarberScheduleModel.fromMap('s1', map);
    expect(back.barbers.map((b) => b.name), ['Ram', 'Sita', 'Hari']);
    expect(back.barbers[1].offDays, ['sun']);
    expect(back.barbers[2].offDates, ['2099-01-05']);
  });

  test('no barbers: the staff field is left out', () {
    expect(salon([]).toMap().containsKey('staff'), isFalse);
  });

  test('bad saved entries are skipped', () {
    final s = BarberScheduleModel.fromMap('s1', {
      'staff': {
        'names': {'0': 'Ram', '12': 'Too far', 'x': 'Bad', '1': '  ', '2': 5},
        'offDays': {'0': 'sun,funday'},
        'offDates': {'0': 'nope,2099-01-01'},
      },
    });
    expect(s.barbers.map((b) => b.name), ['Ram']);
    expect(s.barbers.single.offDays, ['sun']);
    expect(s.barbers.single.offDates, ['2099-01-01']);
  });

  test('free times use the real chair numbers of the working barbers', () {
    final shop = ShopModel(placeId: 's1', name: 'Salon', address: 'Boudha', latitude: 27.7, longitude: 85.3,
        services: const ['haircut']);
    final s = salon([ram, sita]);
    final slots = availableChairSlots(
      barber: shop, schedule: s, date: monday, serviceMinutes: 30,
      occupiedByChair: [{18}, {}], // Ram is busy at 09:00
      chairs: [0, 2],
      now: DateTime(2099, 1, 1),
    );
    final nine = slots.firstWhere((x) => x.startMinute == 540);
    expect(nine.chair, 2); // Sita takes it
    expect(nine.freeChairs, 1);
    expect(slots.firstWhere((x) => x.startMinute == 570).chair, 0);
    expect(() => availableChairSlots(barber: shop, schedule: s, date: monday, serviceMinutes: 30,
        occupiedByChair: [{}], chairs: [0, 2]), throwsArgumentError);
  });
}
