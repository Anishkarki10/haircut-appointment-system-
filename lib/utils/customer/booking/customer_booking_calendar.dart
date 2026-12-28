// Prepares an appointment for the device calendar.
import 'package:add_2_calendar/add_2_calendar.dart';

import '../../../constants/shared/service_catalog.dart';
import '../../../model/shared/booking_slot.dart';

// Open the phone's calendar editor only after a booking is confirmed.
// The customer decides whether to save the event. Notes remain in KapalTime.
// [price] is the booked price when it differs from the draft (a moved
// confirmed booking keeps its original price).
Event bookingCalendarEvent(CustomerSlotDraft draft, String bookingId, {int? price, String? bookedServices}) {
  final slot = draft.slot;
  final saved = bookedServices?.trim() ?? '';
  final names = saved.isEmpty ? draft.services.map((s) => s.name).join(', ') : saved;
  return Event(
    title: 'KapalTime - ${slot.barber.name}',
    description: '$names\n'
        '${formatRupees(price ?? draft.price)}\nBooking reference: $bookingId',
    location: slot.barber.address,
    startDate: slot.startTime.toLocal(),
    endDate: slot.endTime.toLocal(),
  );
}

// Converts the confirmed booking to a calendar event.
Future<bool> addBookingToCalendar(CustomerSlotDraft draft, String bookingId, {int? price, String? bookedServices}) {
  return Add2Calendar.addEvent2Cal(bookingCalendarEvent(draft, bookingId,
      price: price, bookedServices: bookedServices));
}
