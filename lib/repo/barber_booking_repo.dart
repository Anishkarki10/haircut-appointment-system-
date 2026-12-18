import '../model/barber_booking_model.dart';

abstract class BarberBookingRepo {
  Future<List<BarberBookingModel>> getBookingsByDate(String barberId, String date);
  // Bookings on any of these dates ('yyyy-MM-dd'), at most 30 dates.
  Future<List<BarberBookingModel>> getBookingsForDates(String barberId, List<String> dates);
  Future<void> updateStatus(BarberBookingModel booking, String status);
}
