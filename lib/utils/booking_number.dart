// Used by Admin, Customer and Salon · Booking details.
// US #87: a short number people can read out, made from the booking's own id
// so nothing extra is saved. 'aB3dE9...' -> 'KT-AB3DE9'
String bookingNumber(String bookingId) {
  final end = bookingId.length < 6 ? bookingId.length : 6;
  return 'KT-${bookingId.substring(0, end).toUpperCase()}';
}

// The full 20-character reference, exactly as a customer copies it.
bool isBookingReference(String text) =>
    RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(text.trim());
