// Used by Barber · Today and Alerts.
// Reads booking events and writes status changes for the daily list.
import 'dart:async';

import '../model/booking_event.dart';
import '../model/booking_model.dart';
import 'booking_repo.dart';


class BookingRepoImpl implements BookingRepo {
  BookingRepoImpl() : _bookings = _sampleBookings();

  final List<BookingModel> _bookings;

  @override
  Future<List<BookingModel>> getBookingsForDay(String barberId, DateTime day) async {
    await Future<void>.delayed(const Duration(milliseconds: 300)); // feels like a network call
    return _bookings
        .where((b) =>
    b.barberId == barberId &&
        b.startTime.year == day.year &&
        b.startTime.month == day.month &&
        b.startTime.day == day.day)
        .toList();
  }

  @override
  Future<void> updateStatus(String bookingId, BookingStatus status) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final i = _bookings.indexWhere((b) => b.id == bookingId);
    if (i == -1) throw StateError('Booking $bookingId not found');
    _bookings[i] = _bookings[i].copyWith(status: status);
  }

  final _events = StreamController<BookingEvent>.broadcast();
  final List<Timer> _demoTimers = [];


  @override
  Stream<BookingEvent> watchBookingEvents(String barberId) {
    if (_demoTimers.isEmpty) {
      _demoTimers
        ..add(Timer(const Duration(seconds: 8), () => _demoNewRequest(barberId)))
        ..add(Timer(const Duration(seconds: 25), () => _demoCustomerCancels('bk-103')));
    }
    return _events.stream.where((e) => e.booking.barberId == barberId);
  }

  void _demoNewRequest(String barberId) {
    final now = DateTime.now();
    var start = now.add(const Duration(minutes: 90));
    start = DateTime(start.year, start.month, start.day, start.hour, (start.minute ~/ 15) * 15);
    if (start.day != now.day) start = DateTime(now.year, now.month, now.day, 23, 30); // stay on today
    final booking = BookingModel(
      id: 'bk-${now.millisecondsSinceEpoch}',
      barberId: barberId,
      customerName: 'Aiden Clarke',
      customerPhone: '07888 123456',
      service: 'Skin fade',
      price: 26,
      durationMinutes: 45,
      startTime: start,
      status: BookingStatus.pending,
    );
    _bookings.add(booking);
    _events.add(BookingEvent(type: BookingEventType.newRequest, booking: booking, at: now));
  }

  void _demoCustomerCancels(String bookingId) {
    final i = _bookings.indexWhere((b) => b.id == bookingId);
    if (i == -1 || _bookings[i].status != BookingStatus.confirmed) return; // already handled by the barber
    _bookings[i] = _bookings[i].copyWith(status: BookingStatus.cancelled);
    _events.add(BookingEvent(type: BookingEventType.cancelledByCustomer, booking: _bookings[i], at: DateTime.now()));
  }

  void dispose() {
    for (final t in _demoTimers) {
      t.cancel();
    }
    _events.close();
  }

  static List<BookingModel> _sampleBookings() {
    final now = DateTime.now();
    DateTime at(int hour, int minute) => DateTime(now.year, now.month, now.day, hour, minute);
    BookingModel b(String id, DateTime start, String name, String phone, String service, int price, int minutes,
        BookingStatus status, [String? notes]) =>
        BookingModel(
          id: id,
          barberId: 'barber-1',
          customerName: name,
          customerPhone: phone,
          service: service,
          price: price,
          durationMinutes: minutes,
          startTime: start,
          status: status,
          notes: notes,
        );

    return [
      b('bk-101', at(10, 0), 'Noah Williams', '07123 456789', 'Classic cut', 22, 30, BookingStatus.confirmed,
          'Keep the length on top, short back and sides.'),
      b('bk-102', at(11, 30), 'Mason Reid', '07222 111333', 'Skin fade', 26, 45, BookingStatus.pending),
      b('bk-103', at(12, 30), 'Ethan Cole', '07333 444555', 'Skin fade', 26, 45, BookingStatus.confirmed),
      b('bk-104', at(14, 0), 'Sam Khan', '07444 555666', 'Beard trim', 14, 20, BookingStatus.confirmed),
      b('bk-105', at(15, 0), 'Leo Brooks', '07555 666777', 'Classic cut', 22, 30, BookingStatus.pending),
      b('bk-106', at(16, 15), 'Jamie Fox', '07666 777888', 'Classic cut', 22, 30, BookingStatus.confirmed),
      b('bk-107', at(17, 0), 'Owen Hart', '07777 888999', 'Beard trim', 14, 20, BookingStatus.cancelled),
    ];
  }
}
