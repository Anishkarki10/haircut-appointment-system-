import '../constants/service_catalog.dart';
import '../widgets/shop_model.dart';
import 'barber_schedule_model.dart';

// Dates are calendar dates in Nepal, regardless of the phone's time zone.
const nepalOffset = Duration(hours: 5, minutes: 45);
const bookingBlockMinutes = 30;
const bookingHorizonDays = 60;

DateTime nepalToday([DateTime? now]) {
  final local = (now ?? DateTime.now()).toUtc().add(nepalOffset);
  return DateTime.utc(local.year, local.month, local.day);
}

DateTime bookingDay(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

DateTime bookingInstant(DateTime day, int minute) =>
    bookingDay(day).subtract(nepalOffset).add(Duration(minutes: minute));

int reservedMinutesFor(int minutes) =>
    ((minutes + bookingBlockMinutes - 1) ~/ bookingBlockMinutes) *
        bookingBlockMinutes;

class CustomerBookingSlot {
  const CustomerBookingSlot({required this.barber, required this.date,
    required this.startMinute, required this.serviceMinutes});

  final ShopModel barber;
  final DateTime date;
  final int startMinute;
  final int serviceMinutes;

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
  CustomerSlotDraft({required this.slot, required List<String> serviceIds})
      : serviceIds = List.unmodifiable(serviceIds);
  final CustomerBookingSlot slot;
  final List<String> serviceIds;

  List<CatalogService> get services => [
    for (final service in serviceCatalog)
      if (serviceIds.contains(service.id)) service,
  ];
  int get price => services.fold(0, (int sum, s) => sum + s.price);
  int get minutes => services.fold(0, (int sum, s) => sum + s.minutes);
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
      serviceMinutes <= 0 || serviceMinutes > 255 || day.isBefore(today) ||
      day.isAfter(today.add(const Duration(days: bookingHorizonDays)))) return [];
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