// Used by Barber · Appointments and Booking History.
// Defines how the barber loads and updates appointments.
import '../model/barber_booking_model.dart';

abstract class BarberBookingRepo {
  Future<List<BarberBookingModel>> getBookingsByDate(String barberId, String date);
  // Bookings on any of these dates ('yyyy-MM-dd'), at most 30 dates.
  Future<List<BarberBookingModel>> getBookingsForDates(String barberId, List<String> dates);
  // Bookings on these dates, again every time one changes (for alerts).
  Stream<List<BarberBookingModel>> watchBookingsForDates(String barberId, List<String> dates);
  // This customer's bookings at this salon, newest first.
  Future<List<BarberBookingModel>> getCustomerVisits(String barberId, String customerId);
  Future<void> updateStatus(BarberBookingModel booking, String status);
  // US37: cancel a booking that hasn't started and free its time. The
  // customer sees [reason].
  Future<void> cancelBooking(BarberBookingModel booking, String reason);
  // Book a free chair for someone who walked in. [date] is the Nepal date.
  // A blank name is saved as "Walk-in".
  Future<BarberBookingModel> addWalkIn({
    required String barberId,
    required DateTime date,
    required int startMinute,
    required List<String> serviceIds,
    String name = '',
    String phone = '',
    int? chair, // a named barber's chair, or null for the first free one
  });
}
