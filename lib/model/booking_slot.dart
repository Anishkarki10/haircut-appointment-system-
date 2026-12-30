// Used by Customer and barber · Booking Time and Schedule.
// Describes one time slot used to check booking availability.
// Calculates valid booking times and the chair blocks needed for each service.
import '../constants/service_catalog.dart';
import 'shop_model.dart';
import 'barber_schedule_model.dart';

// Dates are calendar dates in Nepal, regardless of the phone's time zone.
const nepalOffset = Duration(hours: 5, minutes: 45);
const bookingBlockMinutes = 30;
const bookingHorizonDays = 60;

// Returns today's date in Nepal.
DateTime nepalToday([DateTime? now]) {
  final local = (now ?? DateTime.now()).toUtc().add(nepalOffset);
  return DateTime.utc(local.year, local.month, local.day);
}

// Removes the time portion from the selected date.
DateTime bookingDay(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

// Converts a date and minute of the day into the booking instant.
DateTime bookingInstant(DateTime day, int minute) =>
    bookingDay(day).subtract(nepalOffset).add(Duration(minutes: minute));

// Rounds the service duration to the booking block size.
int reservedMinutesFor(int minutes) =>
    ((minutes + bookingBlockMinutes - 1) ~/ bookingBlockMinutes) *
        bookingBlockMinutes;

// Salon capacity: each barber working that day is one "chair", stored as its
// own day document. Chair 0 keeps the original id ('2026-12-18') so older
// bookings still work; chair 1 is '2026-12-18_1', and so on.
String chairDayId(String dateKey, int chair) {
  if (chair == 0) return dateKey;
  return '${dateKey}_$chair';
}

class CustomerBookingSlot {
  const CustomerBookingSlot({required this.barber, required this.date,
    required this.startMinute, required this.serviceMinutes,
    this.chair = 0, this.freeChairs = 1, this.totalChairs = 1, this.chosenBarber, this.namedTeam = false});

  final ShopModel barber;
  final DateTime date;
  final int startMinute;
  final int serviceMinutes;
  // The first free chair, which a booking for this slot will use.
  final int chair;
  // How many chairs are free at this time ("2 left").
  final int freeChairs;
  // How many chairs (barbers) the salon has that day.
  final int totalChairs;
  // The barber the customer picked, or null for "any free barber".
  final SalonBarber? chosenBarber;
  // True when the salon has named barbers but the customer took any of them.
  final bool namedTeam;

  // The same time at a salon with named barbers, any free one.
  CustomerBookingSlot withAnyBarber() => CustomerBookingSlot(
      barber: barber, date: date, startMinute: startMinute, serviceMinutes: serviceMinutes,
      chair: chair, freeChairs: freeChairs, totalChairs: totalChairs, namedTeam: true);

  // The same time, booked with [barber].
  CustomerBookingSlot withBarber(SalonBarber barber) => CustomerBookingSlot(
      barber: this.barber, date: date, startMinute: startMinute, serviceMinutes: serviceMinutes,
      chair: barber.chair, freeChairs: 1, totalChairs: 1, chosenBarber: barber);

  int get endMinute => startMinute + serviceMinutes;
  int get reservedEndMinute => startMinute + reservedMinutesFor(serviceMinutes);
  DateTime get startTime => bookingInstant(date, startMinute);
  DateTime get endTime => bookingInstant(date, endMinute);
  DateTime get reservedUntil => bookingInstant(date, reservedEndMinute);
  List<int> get blocks => [
    for (int minute = startMinute; minute < reservedEndMinute;
    minute += bookingBlockMinutes) minute ~/ bookingBlockMinutes,
  ];
}

// A selection is not a booking. US24 will pass this to the reservation method.
class CustomerSlotDraft {
  CustomerSlotDraft({required this.slot, required List<String> serviceIds, this.bookedMinutes})
      : serviceIds = List.unmodifiable(serviceIds);
  final CustomerBookingSlot slot;
  final List<String> serviceIds;
  // Set when moving a confirmed booking: it keeps the length it was booked at,
  // even if the salon has changed the service since.
  final int? bookedMinutes;

  List<CatalogService> get services => [
    for (final service in [...serviceCatalog, ...slot.barber.ownServices])
      if (serviceIds.contains(service.id)) service,
  ];
  // The salon's own prices (catalog price where it has none). The rules
  // check this total against the salon's published prices.
  int get price => services.fold(0, (int sum, s) => sum + slot.barber.priceOf(s));
  // At the salon's own times; the rules check this against its listing.
  int get minutes => bookedMinutes ?? services.fold(0, (int sum, s) => sum + slot.barber.minutesOf(s));
  bool get valid => serviceIds.isNotEmpty && services.length == serviceIds.length
      && serviceIds.toSet().length == serviceIds.length
      && minutes == slot.serviceMinutes;
}

// Only complete consecutive blocks that fit inside saved working hours qualify.
List<CustomerBookingSlot> availableBookingSlots({
  required ShopModel barber,
  required BarberScheduleModel schedule,
  required DateTime date,
  required int serviceMinutes,
  required Set<int> occupied,
  DateTime? now,
}) {
  final day = bookingDay(date);
  final current = (now ?? DateTime.now()).toUtc();
  final today = nepalToday(current);
  if (schedule.barberId != barber.placeId || !barber.acceptingClients ||
      serviceMinutes <= 0 || serviceMinutes > maxBookingMinutes || day.isBefore(today) ||
      day.isAfter(today.add(const Duration(days: bookingHorizonDays)))) {
    return [];
  }
  final hours = schedule.hoursOn(day);
  if (hours == null || !hours.isValid) return [];
  final breaks = schedule.breaksOn(BarberScheduleModel.keyForDate(day));
  final reserved = reservedMinutesFor(serviceMinutes);
  final first = ((hours.open + bookingBlockMinutes - 1) ~/ bookingBlockMinutes) *
      bookingBlockMinutes;
  final slots = <CustomerBookingSlot>[];
  for (int start = first; start + reserved <= hours.close; start += bookingBlockMinutes) {
    final slot = CustomerBookingSlot(barber: barber, date: day,
        startMinute: start, serviceMinutes: serviceMinutes);
    if (!slot.startTime.isAfter(current)) continue;
    if (breaks.any((b) => start < b.end && start + reserved > b.start)) continue;
    if (slot.blocks.any(occupied.contains)) continue;
    slots.add(slot);
  }
  return slots;
}
// Combine each chair's free times into one list. [occupiedByChair] has one
// set of taken blocks per chair. [chairs] gives each set's chair number
// (named barbers can use chairs like 0, 2, 3); by default index = chair.
// A time is offered while at least one chair is free, and books the lowest
// free chair.
List<CustomerBookingSlot> availableChairSlots({
  required ShopModel barber,
  required BarberScheduleModel schedule,
  required DateTime date,
  required int serviceMinutes,
  required List<Set<int>> occupiedByChair,
  List<int>? chairs,
  DateTime? now,
}) {
  final numbers = chairs ?? [for (var i = 0; i < occupiedByChair.length; i++) i];
  if (numbers.length != occupiedByChair.length) throw ArgumentError('One chair number per chair.');
  final firstChair = <int, int>{};
  final freeCount = <int, int>{};
  final sample = <int, CustomerBookingSlot>{};
  for (int i = 0; i < occupiedByChair.length; i++) {
    final slots = availableBookingSlots(barber: barber, schedule: schedule, date: date,
        serviceMinutes: serviceMinutes, occupied: occupiedByChair[i], now: now);
    for (final slot in slots) {
      firstChair.putIfAbsent(slot.startMinute, () => numbers[i]);
      freeCount[slot.startMinute] = (freeCount[slot.startMinute] ?? 0) + 1;
      sample.putIfAbsent(slot.startMinute, () => slot);
    }
  }
  final result = <CustomerBookingSlot>[];
  for (final start in sample.keys.toList()..sort()) {
    result.add(CustomerBookingSlot(barber: barber, date: sample[start]!.date,
        startMinute: start, serviceMinutes: serviceMinutes,
        chair: firstChair[start]!, freeChairs: freeCount[start]!,
        totalChairs: occupiedByChair.length));
  }
  return result;
}