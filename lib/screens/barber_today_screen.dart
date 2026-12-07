import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/booking_model.dart';
import '../utils/barber_date_format.dart';
import '../viewmodel/booking_viewmodel.dart';
import '../widgets/barber_appointment_tile.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_today_summary.dart';
import 'barber_view_appointment.dart';

/// US39 – View today's appointments (Figma: Barber → Today).
///
/// Needs a [BookingViewModel] above it (BarberHomeScreen provides one).
class BarberTodayScreen extends StatelessWidget {
  const BarberTodayScreen({super.key, this.barberName = 'Ram'});

  /// First name used in the greeting.
  final String barberName;

  void _open(BuildContext context, BookingModel b) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => BarberViewAppointmentScreen(
        customerName: b.customerName,
        customerPhone: b.customerPhone,
        date: formatLongDate(b.startTime),
        time: formatHhMm(b.startTime),
        service: b.service,
        duration: b.durationMinutes,
        price: b.price,
        status: b.status.label,
        notes: b.notes,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookingViewModel>();
    final now = DateTime.now();
    final appointments = vm.todayAppointments;

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: RefreshIndicator(
          color: BarberColors.green,
          onRefresh: vm.loadToday,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 40),
            children: [
              BarberBrandHeader(
                trailing: BarberIconButton(icon: Icons.notifications_none_rounded, tooltip: 'Alerts', onPressed: () {}),
              ),

              // home-header
              Text(formatDayLabel(now),
                  style: barberText(11, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.6)),
              const SizedBox(height: 7),
              Text('${greetingFor(now)}, $barberName.',
                  style: barberText(25, weight: FontWeight.w800, spacing: -0.9, height: 1.2)),
              const SizedBox(height: 22),

              BarberTodaySummary(
                bookedCount: vm.bookedCount,
                bookedValue: vm.bookedValue,
                firstClient: vm.firstClientTime == null ? '—' : formatHhMm(vm.firstClientTime!),
              ),

              BarberSectionRow(
                'Today',
                trailing: Text('In time order', style: barberText(12, color: BarberColors.muted)),
              ),

              if (vm.isLoading && appointments.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator(color: BarberColors.green)),
                )
              else if (vm.error != null)
                _message(Icons.error_outline, vm.error!)
              else if (appointments.isEmpty)
                  _message(Icons.event_available_outlined, 'No appointments today.\nNew bookings will appear here.')
                else
                  for (final b in appointments) BarberAppointmentTile(booking: b, onTap: () => _open(context, b)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _message(IconData icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        Icon(icon, size: 28, color: BarberColors.green),
        const SizedBox(height: 12),
        Text(text, textAlign: TextAlign.center, style: barberText(13, color: BarberColors.muted, height: 1.5)),
      ],
    ),
  );
}
