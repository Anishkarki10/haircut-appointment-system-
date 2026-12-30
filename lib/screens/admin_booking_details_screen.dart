// US #87: everything about one booking, so the admin can see what happened to it.
import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import '../model/admin_booking.dart';
import '../widgets/admin_booking_status.dart';

class AdminBookingDetailsScreen extends StatelessWidget {
  const AdminBookingDetailsScreen({super.key, required this.booking});

  final AdminBooking booking;

  static Future<void> open(BuildContext context, AdminBooking booking) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AdminBookingDetailsScreen(booking: booking)),
      );

  Widget header(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(booking.number,
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w700, color: AdminColors.text)),
        ),
        AdminBookingStatusChip(booking: booking),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        backgroundColor: AdminColors.background,
        title: const Text('Booking details',
            style: TextStyle(fontWeight: FontWeight.w700, color: AdminColors.text)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            header(context),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
