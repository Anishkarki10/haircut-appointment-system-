import '../model/barber_booking_model.dart';

abstract class BarberBookingRepo {
  Future<List<BarberBookingModel>> getBookingsByDate(String barberId, String date);
  Future<void> updateStatus(BarberBookingModel booking, String status);
}