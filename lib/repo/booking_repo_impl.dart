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
