import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../widgets/barber_badge.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_image_slot.dart';

/// US71 – View appointment (barber side).
///
/// Opened from the barber's Today page. All values have sample defaults so
/// the page also works on its own. When the barber taps "Mark as completed"
/// or "Mark as no-show" the page closes and returns that status text
/// ('Completed' / 'No-show') to the caller.
class BarberViewAppointmentScreen extends StatelessWidget {
  const BarberViewAppointmentScreen({
    super.key,
    this.customerName = 'Noah Williams',
    this.customerPhone = '07123 456789',
    this.customerPhoto,
    this.date = 'Friday, 14 June',
    this.time = '10:00',
    this.service = 'Classic cut',
    this.duration = 30,
    this.price = 22,
    this.status = 'Confirmed',
    this.allowStatusUpdate = true,
    this.notes = 'Keep the length on top, short back and sides. Allergic to strong-scented products.',
  });

  final String customerName;
  final String customerPhone;

  /// Customer photo, e.g. 'assets/images/customer.jpg'. Leave null for the empty slot.
  final String? customerPhoto;
  final String date;
  final String time;
  final String service;
  final int duration;
  final int price;
  final String status;
  final bool allowStatusUpdate;
  final String? notes;

  bool get _canUpdate => allowStatusUpdate && status == 'Confirmed';

  BarberTone get _tone => switch (status) {
    'Pending' => BarberTone.amber,
    'Cancelled' => BarberTone.red,
    'No-show' => BarberTone.grey,
    _ => BarberTone.green,
  };

  String get _endTime {
    final parts = time.split(':');
    final start = int.parse(parts[0]) * 60 + int.parse(parts[1]);
    final end = start + duration;
    return '${(end ~/ 60).toString().padLeft(2, '0')}:${(end % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                children: [
                  const BarberBrandHeader(),
                  // Top bar (topbar)
                  SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        BarberIconButton(
                          icon: Icons.arrow_back,
                          tooltip: 'Go back',
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        Expanded(
                          child: Text('Appointment',
                              textAlign: TextAlign.center, style: barberText(16, weight: FontWeight.w800)),
                        ),
                        BarberIconButton(icon: Icons.phone_outlined, tooltip: 'Call $customerName', onPressed: () {}),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Customer card (profile-card)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: BarberColors.line),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        // 🖼 Customer photo – pass customerPhoto to fill it.
                        BarberImageSlot(assetPath: customerPhoto, width: 52, height: 52, radius: 26),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(customerName, style: barberText(16, weight: FontWeight.w800)),
                              const SizedBox(height: 3),
                              Text(customerPhone, style: barberText(12, color: BarberColors.muted)),
                            ],
                          ),
                        ),
                        BarberBadge(status, tone: _tone),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Booking details (ticket – dashed)
                  CustomPaint(
                    painter: _DashedBorderPainter(),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          _ticketRow(Icons.calendar_month_outlined, 'DATE', date),
                          _ticketRow(Icons.schedule, 'TIME', '$time – $_endTime  ·  $duration min'),
                          _ticketRow(Icons.content_cut, 'SERVICE', service),
                          _ticketRow(Icons.payments_outlined, 'PRICE', 'Rs. $price', last: true),
                        ],
                      ),
                    ),
                  ),

                  // Notes (review-card)
                  if (notes != null && notes!.isNotEmpty) ...[
                    const BarberSectionRow('Customer notes'),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(color: BarberColors.soft, borderRadius: BorderRadius.circular(15)),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.sticky_note_2_outlined, size: 18, color: BarberColors.green),
                          const SizedBox(width: 10),
                          Expanded(child: Text(notes!, style: barberText(13, color: BarberColors.ink, height: 1.5))),
                        ],
                      ),
                    ),
                  ],

                  // History (service-lines)
                  const BarberSectionRow('Past visits with you'),
                  _historyRow('Classic cut', '28 May', 'Rs. 22'),
                  _historyRow('Skin fade', '12 April', 'Rs. 26'),
                ],
              ),
            ),

            // Bottom actions
            if (_canUpdate)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                child: Column(
                  children: [
                    BarberButton(
                      label: 'Mark as completed',
                      icon: Icons.check,
                      expand: true,
                      onPressed: () => Navigator.pop(context, 'Completed'),
                    ),
                    const SizedBox(height: 5),
                    BarberButton(
                      label: 'Mark as no-show',
                      variant: BarberButtonVariant.quiet,
                      onPressed: () => Navigator.pop(context, 'No-show'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _ticketRow(IconData icon, String label, String value, {bool last = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Row(
        children: [
          Icon(icon, size: 20, color: BarberColors.green),
          const SizedBox(width: 13),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: barberText(10, color: BarberColors.muted, spacing: 1)),
              const SizedBox(height: 2),
              Text(value, style: barberText(15, weight: FontWeight.w800)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _historyRow(String service, String date, String price) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: BarberColors.line))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(service, style: barberText(14, weight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(date, style: barberText(12, color: BarberColors.muted)),
              ],
            ),
          ),
          Text(price, style: barberText(14, weight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB8C1BA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}