// Used by Barber · Today and Alerts.
// Defines the requests used to follow daily bookings and status changes.
import '../model/booking_event.dart';
import '../model/booking_model.dart';


abstract class BookingRepo {
  Future<List<BookingModel>> getBookingsForDay(String barberId, DateTime day);

  Future<void> updateStatus(String bookingId, BookingStatus status);


  Stream<BookingEvent> watchBookingEvents(String barberId);
}
