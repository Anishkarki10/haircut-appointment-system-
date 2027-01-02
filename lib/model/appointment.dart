// Used by Customer · Bookings and Appointment Details.
// Reads saved appointments and checks which actions are available.
// Represents a saved appointment and provides labels and status checks for customer screens.
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/service_catalog.dart';
import 'booking_slot.dart';

// Customer history uses the saved booking snapshot, not today's shop price.
class CustomerAppointment {
  CustomerAppointment.fromMap(this.id, Map<String, dynamic> data)
      : customerId = data['customerId'] as String,
        barberId = data['barberId'] as String,
        assignedBarberName = data['assignedBarberName'] as String?,
        barberName = data['barberName'] as String? ?? '',
        shopName = data['shopName'] as String? ?? '',
        serviceIds = List<String>.unmodifiable((data['serviceIds'] as List?)?.whereType<String>() ?? const <String>[]),
        savedServices = data['service'] as String? ?? '',
        price = data['price'] as int,
        durationMinutes = data['durationMinutes'] as int,
        startTime = DateTime.fromMillisecondsSinceEpoch(data['startTime'] as int, isUtc: true),
        endTime = DateTime.fromMillisecondsSinceEpoch(data['endTime'] as int, isUtc: true),
        status = data['status'] as String,
        createdAt = _date(data['createdAt']),
        updatedAt = _date(data['updatedAt']),
        cancelledAt = _date(data['cancelledAt']),
        notes = data['notes'] as String? ?? '',
        cancelledBy = data['cancelledBy'] as String? ?? '',
        cancelReason = data['cancelReason'] as String? ?? '',
        chair = data['chair'] is int ? data['chair'] as int : 0 {
    if (customerId.isEmpty || barberId.isEmpty || price < 0 || durationMinutes <= 0 ||
        endTime.difference(startTime) != Duration(minutes: durationMinutes)) {
      throw const FormatException('Invalid appointment data');
    }
  }

  final String id, customerId, barberId, barberName, shopName, savedServices, status, notes;
  // US37: set when the salon cancelled, with the reason it gave.
  final String cancelledBy, cancelReason;
  // The salon chair (named barber) this booking uses.
  final int chair;
  final String? assignedBarberName;

  // Older bookings only recorded the shop contact. Chairs can be reassigned.
  String get barberLabel {
    final name = assignedBarberName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    return barberName.trim().isEmpty ? 'Barber not recorded' : 'Shop contact · ${barberName.trim()}';
  }

  // Checks whether the saved booking still matches the earlier version.
  bool sameBooking(CustomerAppointment other) =>
      id == other.id && customerId == other.customerId && status == other.status &&
          barberId == other.barberId && chair == other.chair &&
          assignedBarberName == other.assignedBarberName &&
          startTime == other.startTime && endTime == other.endTime &&
          durationMinutes == other.durationMinutes && price == other.price &&
          notes == other.notes && serviceIds.join(',') == other.serviceIds.join(',');

  bool get cancelledBySalon => status == 'cancelled' && cancelledBy == 'salon';
  // US #85: KapalTime cancelled it to resolve a booking conflict.
  bool get cancelledByAdmin => status == 'cancelled' && cancelledBy == 'admin';
  // The customer didn't choose this, so offer another time.
  bool get needsRebooking => cancelledBySalon || cancelledByAdmin;
  final List<String> serviceIds;
  final int price, durationMinutes;
  final DateTime startTime, endTime;
  final DateTime? createdAt, updatedAt, cancelledAt;

  static DateTime? _date(dynamic value) =>
      value is Timestamp ? value.toDate() : null;

  String get serviceLabel {
    final names = <String>[];
    for (final id in serviceIds) {
      final matches = serviceCatalog.where((s) => s.id == id);
      if (matches.isEmpty) return savedServices.isEmpty ? 'Services unavailable' : savedServices;
      names.add(matches.first.name);
    }
    return names.isEmpty ? (savedServices.isEmpty ? 'Services unavailable' : savedServices) : names.join(', ');
  }

  // An elapsed booking is history, not automatically marked completed.
  bool isUpcoming(DateTime now) =>
      (status == 'confirmed' || status == 'pending') && endTime.isAfter(now);

  // Only a visit that has not started can be cancelled by the customer.
  bool canCancel(DateTime now) =>
      (status == 'confirmed' || status == 'pending') && startTime.isAfter(now);

  bool get canRepeat => status == 'completed' && serviceIds.isNotEmpty;

  String get statusLabel => switch (status) {
    'confirmed' => 'Confirmed',
    'pending' => 'Pending',
    'completed' => 'Completed',
    'cancelled' => 'Cancelled',
    'noShow' => 'No-show',
    _ => 'Unknown status',
  };

  String get dateLabel {
    final day = startTime.toUtc().add(nepalOffset);
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${day.day} ${months[day.month - 1]} ${day.year}';
  }

  // Formats the appointment time for display.
  String get timeLabel => '${nepalClock(startTime)} – ${nepalClock(endTime)}';

  // Formats the time using Nepal's time zone.
  static String nepalClock(DateTime instant) {
    final time = instant.toUtc().add(nepalOffset);
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '$hour:${time.minute.toString().padLeft(2, '0')} ${time.hour < 12 ? 'AM' : 'PM'}';
  }
}

// Divides bookings between the upcoming and past tabs.
List<CustomerAppointment> appointmentsForTab(List<CustomerAppointment> bookings,
    {required bool past, required DateTime now}) {
  final results = bookings.where((b) => b.isUpcoming(now) != past).toList();
  results.sort((a, b) {
    final dateOrder = past ? b.startTime.compareTo(a.startTime) : a.startTime.compareTo(b.startTime);
    return dateOrder == 0 ? a.id.compareTo(b.id) : dateOrder;
  });
  return results;
}