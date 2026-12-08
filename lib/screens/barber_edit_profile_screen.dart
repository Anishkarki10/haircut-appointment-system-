import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../widgets/barber_switch.dart';
import '../widgets/barber_toast.dart';
import '../widgets/barber_top_bar.dart';
import 'barber_profile_screen.dart';

/// Edit public profile ("Your storefront"). Returns the updated
/// [BarberProfile] when "Publish changes" is tapped.
class BarberEditProfileScreen extends StatefulWidget {
  const BarberEditProfileScreen({super.key, required this.profile});
  final BarberProfile profile;

  @override
  State<BarberEditProfileScreen> createState() => _BarberEditProfileScreenState();
}

class _BarberEditProfileScreenState extends State<BarberEditProfileScreen> {
  static const _aboutLimit = 180;

  late final name = TextEditingController(text: widget.profile.name);
  late final title = TextEditingController(text: widget.profile.title);
  late final about = TextEditingController(text: widget.profile.about);
  late final specialty = TextEditingController(text: widget.profile.specialty);
  late bool acceptingClients = widget.profile.acceptingClients;

  bool get _canSave => name.text.trim().isNotEmpty && title.text.trim().isNotEmpty;

  @override
  void dispose() {
    for (final c in [name, title, about, specialty]) {
      c.dispose();
    }
    super.dispose();
  }

  void _publish() {
    // Tidy the comma-separated list: trim each item and drop empty ones.
    final specialties = specialty.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .join(', ');
    Navigator.pop(
      context,
      widget.profile.copyWith(
        name: name.text.trim(),
        title: title.text.trim(),
        about: about.text.trim(),
        specialty: specialties,
        acceptingClients: acceptingClients,
      ),
    );
  }

  // ---------------- Pieces ----------------

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(text, style: barberText(11, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.4)),
    );
  }

  InputDecoration _decoration({String? hint, String? counter}) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: barberText(15, color: BarberColors.muted),
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      counterText: counter,
      counterStyle: barberText(10.5, color: BarberColors.muted),
      contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
      enabledBorder: border(BarberColors.line),
      focusedBorder: border(BarberColors.green, 1.5),
    );
  }

  Widget _field(String label, TextEditingController controller, {String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label),
          TextField(
            controller: controller,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.sentences,
            style: barberText(15),
            decoration: _decoration(hint: hint),
          ),
        ],
      ),
    );
  }

  Widget _aboutField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('ABOUT YOUR WORK'),
          Stack(
            children: [
              TextField(
                controller: about,
                minLines: 4,
                maxLines: 6,
                maxLength: _aboutLimit,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.sentences,
                style: barberText(15, height: 1.45),
                // Counter is drawn inside the box (bottom-right) like the design.
                decoration: _decoration(hint: 'Tell customers about your style', counter: '')
                    .copyWith(contentPadding: const EdgeInsets.fromLTRB(14, 15, 14, 30)),
              ),
              Positioned(
                right: 12,
                bottom: 10,
                child: Text('${about.text.length}/$_aboutLimit',
                    style: barberText(10.5, color: BarberColors.muted)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _acceptingCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(color: BarberColors.ink, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Accepting new clients',
                    style: barberText(14, weight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 3),
                Text('Customers can book you directly.', style: barberText(11.5, color: Colors.white70)),
              ],
            ),
          ),
          BarberSwitch(value: acceptingClients, onChanged: (v) => setState(() => acceptingClients = v)),
        ],
      ),
    );
  }

  Widget _portfolioCard() {
    return InkWell(
      onTap: () => showBarberToast(context, 'Portfolio coming soon'),
      borderRadius: BorderRadius.circular(16),
      child: CustomPaint(
        painter: _DashedBorderPainter(color: const Color(0xFFCBD1CC), radius: 16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: BarberColors.mint, borderRadius: BorderRadius.circular(11)),
                child: const Icon(Icons.photo_camera_outlined, size: 20, color: BarberColors.green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Work portfolio', style: barberText(14, weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('Add photos of your recent cuts.', style: barberText(11.5, color: BarberColors.muted)),
                  ],
                ),
              ),
              Text('Manage', style: barberText(13, weight: FontWeight.w800, color: BarberColors.green)),
            ],
          ),
        ),
      ),
    );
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  const BarberTopBar(title: 'Public profile'),
                  Text('YOUR STOREFRONT',
                      style: barberText(11, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.6)),
                  const SizedBox(height: 8),
                  Text('Show clients your best work.',
                      style: barberText(30, weight: FontWeight.w800, spacing: -1, height: 1.1)),
                  const SizedBox(height: 10),
                  Text('These details appear when customers choose a barber.',
                      style: barberText(14, color: BarberColors.muted, height: 1.45)),
                  const SizedBox(height: 20),
                  _acceptingCard(),
                  _field('DISPLAY NAME', name, hint: 'Your name'),
                  _field('PROFESSIONAL TITLE', title, hint: 'e.g. Senior barber'),
                  _aboutField(),
                  _label('SPECIALTIES'),
                  TextField(
                    controller: specialty,
                    textCapitalization: TextCapitalization.words,
                    style: barberText(15),
                    decoration: _decoration(hint: 'e.g. Skin fades, Beard work'),
                  ),
                  const SizedBox(height: 7),
                  Text('Separate each specialty with a comma.', style: barberText(11, color: BarberColors.muted)),
                  const SizedBox(height: 20),
                  _portfolioCard(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _canSave ? _publish : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: BarberColors.green,
                    disabledBackgroundColor: BarberColors.green.withValues(alpha: 0.4),
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shadowColor: BarberColors.green.withValues(alpha: 0.3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Publish changes',
                      style: barberText(15, weight: FontWeight.w800, color: Colors.white)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dashed rounded outline for the portfolio card.
class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    const dash = 5.0, gap = 4.0;
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += dash + gap) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color || old.radius != radius;
}
