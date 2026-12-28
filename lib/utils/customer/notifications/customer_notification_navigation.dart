// Opens the related booking or review when a notification is selected.
import 'package:flutter/material.dart';
import '../../../model/shared/appointment.dart';
import '../../../screens/customer/booking/customer_appointment_details_screen.dart';
import '../../../screens/customer/reviews/customer_review_screen.dart';

// Both the inbox and device notifications use the same destination.
Future<void> openCustomerNotification(BuildContext context,
    CustomerAppointment appointment, {required bool review}) async {
  await Navigator.push(context, MaterialPageRoute(builder: (_) =>
  review ? CustomerReviewScreen(appointmentId: appointment.id,
      barberName: appointment.barberName)
      : CustomerAppointmentDetailsScreen(appointment: appointment),
  ));
}
