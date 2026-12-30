// US #87: everything about one booking, so the admin can see what happened to it.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/admin_colors.dart';
import '../constants/service_catalog.dart';
import '../model/admin_booking.dart';
import '../utils/admin_dates.dart';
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
        Flexible(
          child: Text(booking.number,
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w700, color: AdminColors.text)),
        ),
        IconButton(
          tooltip: 'Copy booking number',
          onPressed: () => copy(context, booking.number, 'Booking number copied'),
          icon: const Icon(Icons.copy_outlined, size: 18, color: AdminColors.secondary),
        ),
        const Spacer(),
        AdminBookingStatusChip(booking: booking),
      ],
    );
  }

  Widget section(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: AdminColors.primary)),
          ...children,
        ],
      ),
    );
  }

  Widget detail(IconData icon, String label, String value) {
    final empty = value.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AdminColors.secondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AdminColors.secondary)),
                const SizedBox(height: 2),
                Text(empty ? 'Not provided' : value.trim(),
                    style: TextStyle(
                        fontSize: 14, color: empty ? AdminColors.secondary : AdminColors.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget appointment() => section('Appointment', [
        detail(Icons.calendar_today_outlined, 'Date', adminDayLabel(booking.date)),
        detail(Icons.schedule_outlined, 'Time', '${booking.timeRange} (${booking.durationMinutes} min)'),
        detail(Icons.content_cut_outlined, 'Services', booking.service),
        detail(Icons.payments_outlined, 'Price', formatRupees(booking.price)),
      ]);

  // Opens the phone app, or copies the number when there isn't one.
  Future<void> call(BuildContext context) async {
    final phone = booking.customerPhone.replaceAll(' ', '');
    try {
      if (await launchUrl(Uri(scheme: 'tel', path: phone))) return;
    } catch (_) {
      // No phone app on this device: copy it below.
    }
    if (context.mounted) await copy(context, phone, 'Phone number copied');
  }

  Future<void> copy(BuildContext context, String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget people(BuildContext context) => section('Customer and salon', [
        detail(Icons.person_outline, booking.walkIn ? 'Walk-in customer' : 'Customer', booking.customerName),
        detail(Icons.phone_outlined, 'Phone', booking.customerPhone),
        if (booking.customerPhone.trim().isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => call(context),
              style: TextButton.styleFrom(foregroundColor: AdminColors.primary),
              icon: const Icon(Icons.call_outlined, size: 18),
              label: const Text('Call customer'),
            ),
          ),
        detail(Icons.storefront_outlined, 'Salon', booking.shopName),
        detail(Icons.event_seat_outlined, 'Barber',
            booking.barberName.isEmpty ? 'Chair ${booking.chair + 1}' : booking.barberName),
        if (booking.notes.trim().isNotEmpty)
          detail(Icons.notes_outlined, 'Customer\'s notes', booking.notes),
      ]);

  // What happened, in order. Salons don't save when they finish a visit, so
  // completed and missed bookings only say so.
  Widget history() => section('What happened', [
        detail(Icons.add_circle_outline, booking.walkIn ? 'Added by the salon' : 'Booked by the customer',
            booking.createdAt == null ? 'Time not recorded' : adminTimestampLabel(booking.createdAt!)),
        if (booking.status == 'cancelled')
          detail(AdminBookingStatusChip.iconOf('cancelled'), 'Cancelled by ${booking.cancelledByLabel}',
              booking.cancelledAt == null ? 'Time not recorded' : adminTimestampLabel(booking.cancelledAt!)),
        if (booking.status == 'cancelled' && booking.cancelReason.trim().isNotEmpty)
          detail(Icons.chat_bubble_outline, 'Reason given', booking.cancelReason),
        if (booking.status == 'completed')
          detail(AdminBookingStatusChip.iconOf('completed'), 'Visit', 'Marked as completed by the salon'),
        if (booking.status == 'noShow')
          detail(AdminBookingStatusChip.iconOf('noShow'), 'Visit', 'The customer didn\'t come'),
      ]);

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
            history(),
            appointment(),
            people(context),
          ],
        ),
      ),
    );
  }
}
