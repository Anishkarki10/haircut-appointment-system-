// Formats the barber, time and duration shown in the booking screens.
import '../../../model/shared/shop_model.dart';

// Formats the barber name for display.
String barberLabel(ShopModel barber) {
  return barber.barberName.trim().isEmpty ? barber.name : barber.barberName;
}

// Formats the appointment duration for display.
String durationLabel(int minutes) {
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  return remainder == 0 ? '$hours hr' : '$hours hr $remainder min';
}

// "30 min", or "30 min – 45 min" when salons take different times.
String minutesLabel((int, int) range) {
  final (shortest, longest) = range;
  return shortest == longest ? durationLabel(shortest) : '${durationLabel(shortest)} – ${durationLabel(longest)}';
}


// Formats the appointment time for display.
String timeLabel(int minute) {
  final h = minute ~/ 60;
  final m = (minute % 60).toString().padLeft(2, '0');
  final hour = h % 12 == 0 ? 12 : h % 12;
  return '$hour:$m ${h % 24 < 12 ? 'AM' : 'PM'}';
}
