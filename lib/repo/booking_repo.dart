import '../model/booking_model.dart';


abstract class BookingRepo {
  Future<List<BookingModel>> getBookingsForDay(String barberId, DateTime day);
}
