import 'package:add_2_calendar/add_2_calendar.dart';

import '../constants/service_catalog.dart';
import '../model/customer_booking_slot.dart';

// Open the phone's calendar editor only after a booking is confirmed.
// The customer decides whether to save the event. Notes remain in KapalTime.
// [price] is the booked price when it differs from the draft (a moved
// confirmed booking keeps its original price).
Event bookingCalendarEvent(CustomerSlotDraft draft, String bookingId, {int? price}) {
  final slot = draft.slot;
  return Event(
    title: 'KapalTime - ${slot.barber.name}',
    description: '${draft.services.map((s) => s.name).join(', ')}\n'
        '${formatRupees(price ?? draft.price)}\nBooking reference: $bookingId',
    location: slot.barber.address,
    startDate: slot.startTime.toLocal(),
    endDate: slot.endTime.toLocal(),
  );
}

Future<bool> addBookingToCalendar(CustomerSlotDraft draft, String bookingId, {int? price}) {
  return Add2Calendar.addEvent2Cal(bookingCalendarEvent(draft, bookingId, price: price));
}