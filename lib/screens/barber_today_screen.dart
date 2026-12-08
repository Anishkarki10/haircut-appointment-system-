import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/booking_model.dart';
import '../utils/barber_date_format.dart';
import '../viewmodel/booking_viewmodel.dart';
import '../widgets/barber_appointment_tile.dart';
import '../widgets/barber_badge.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_complete_sheet.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_request_card.dart';
import '../widgets/barber_toast.dart';
import '../widgets/barber_today_summary.dart';
import 'barber_view_appointment.dart';


class BarberTodayScreen extends StatelessWidget {
  const BarberTodayScreen({super.key, this.barberName = 'Ram'});

  final String barberName;

  Future<void> _open(BuildContext context, BookingViewModel vm, BookingModel b) async {
    final result = await Navigator.of(context).push<String>(MaterialPageRoute(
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
    if (!context.mounted) return;
    if (result == BookingStatus.completed.label) await _markCompleted(context, vm, b);

    if (result == BookingStatus.noShow.label) await _markNoShow(context, vm, b);
  }


  Future<void> _complete(BuildContext context, BookingViewModel vm, BookingModel b) async {
    final choice = await showCompleteAppointmentSheet(context, b, allowNoShow: vm.canMarkNoShow(b));
    if (!context.mounted) return;
    if (choice == BookingStatus.completed) await _markCompleted(context, vm, b);
    if (choice == BookingStatus.noShow) await _markNoShow(context, vm, b);
  }

  Future<void> _markCompleted(BuildContext context, BookingViewModel vm, BookingModel b) async {
    final ok = await vm.completeAppointment(b.id);
    if (!context.mounted) return;
    showBarberToast(context, ok ? '${b.customerName} completed' : 'Could not complete the appointment. Please try again.');
  }


  Future<void> _markNoShow(BuildContext context, BookingViewModel vm, BookingModel b) async {
    if (!vm.canMarkNoShow(b)) {
      showBarberToast(context, 'You can mark a no-show once it is ${formatHhMm(b.startTime)}.');
      return;
    }
    if (!await confirmNoShow(context, b) || !context.mounted) return;
    final ok = await vm.markNoShow(b.id);
    if (!context.mounted) return;
    showBarberToast(context, ok ? '${b.customerName} marked as no-show' : 'Could not save the no-show. Please try again.');
  }

  Future<void> _reply(BuildContext context, BookingViewModel vm, BookingModel b, {required bool confirm}) async {
    final ok = confirm ? await vm.confirmRequest(b.id) : await vm.declineRequest(b.id);
    if (!context.mounted) return;
    showBarberToast(
      context,
      ok
          ? '${b.customerName} ${confirm ? 'confirmed' : 'declined'}'
          : 'Could not save your reply. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookingViewModel>();
    final now = DateTime.now();
    final appointments = vm.todayAppointments;
    final requests = vm.pendingRequests;
    final current = vm.currentAppointment;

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

              // US69 – Needs your reply
              if (requests.isNotEmpty) ...[
                BarberSectionRow(
                  'Needs your reply',
                  trailing: BarberBadge('${requests.length}', tone: BarberTone.amber),
                ),
                for (final b in requests)
                  BarberRequestCard(
                    booking: b,
                    busy: vm.isBusy(b.id),
                    onConfirm: () => _reply(context, vm, b, confirm: true),
                    onDecline: () => _reply(context, vm, b, confirm: false),
                  ),
              ],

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
                  for (final b in appointments)
                    BarberAppointmentTile(
                      booking: b,
                      onTap: () => _open(context, vm, b),
                      // US70 – the current appointment gets "Complete" (Figma), the rest "View".
                      isCurrent: b.id == current?.id,
                      actionLabel: b.id == current?.id ? 'Complete' : 'View',
                      onAction: b.id == current?.id ? () => _complete(context, vm, b) : null,
                      busy: vm.isBusy(b.id),
                    ),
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
