// Walk-in form, opened from a free time on the Today tab.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/barber_theme.dart';
import '../model/barber_schedule_model.dart';
import '../constants/shared/service_catalog.dart';
import '../model/shared/booking_slot.dart';
import 'barber_button.dart';

// What the owner entered. The screen saves it.
class WalkInRequest {
  const WalkInRequest({required this.serviceIds, required this.name, required this.phone, this.chair});
  final List<String> serviceIds;
  final String name;
  final String phone;
  final int? chair; // the barber picked, or null for any free barber
}

class BarberWalkInSheet extends StatefulWidget {
  const BarberWalkInSheet({
    super.key,
    required this.timeLabel,
    required this.dayLabel,
    required this.freeChairs,
    required this.totalChairs,
    required this.freeMinutes,
    required this.services,
    required this.prices,
    this.barbers = const [],
    this.durations = const {},
  });

  final String timeLabel; // "10:30"
  final String dayLabel; // "Today" or "Sat, 21 Dec"
  final int freeChairs;
  final int totalChairs;
  // How long the time stays free from the start (30-minute blocks).
  final int freeMinutes;
  // The services the salon offers, with its own prices.
  final List<CatalogService> services;
  final Map<String, int> prices;
  // Named barbers free at this time. Empty when the salon has none.
  final List<SalonBarber> barbers;
  // The salon's own service times, if it set any.
  final Map<String, int> durations;

  @override
  State<BarberWalkInSheet> createState() => _BarberWalkInSheetState();
}

class _BarberWalkInSheetState extends State<BarberWalkInSheet> {
  final Set<String> picked = {};
  int? chair; // null = any free barber
  final name = TextEditingController();
  final phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Most walk-ins want a haircut, so tick it when the salon offers it.
    if (widget.services.any((s) => s.id == 'haircut')) picked.add('haircut');
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    super.dispose();
  }

  List<CatalogService> get _chosen => widget.services.where((s) => picked.contains(s.id)).toList();
  int get _minutes => _chosen.fold(0, (int sum, s) => sum + minutesFor(s, widget.durations));
  int get _total => _chosen.fold(0, (int sum, s) => sum + priceFor(s, widget.prices));
  bool get _fits => reservedMinutesFor(_minutes) <= widget.freeMinutes;
  // Too many own services, or too long for one booking.
  String? get _limit => serviceLimitMessage(_chosen, durations: widget.durations);
  bool get _canSave => picked.isNotEmpty && _fits && _limit == null;

  Widget _barberChip(String label, int? value) {
    final active = chair == value;
    return ChoiceChip(
      label: Text(label, style: barberText(12.5, weight: FontWeight.w600, color: active ? Colors.white : BarberColors.ink)),
      selected: active,
      showCheckmark: false,
      selectedColor: BarberColors.green,
      backgroundColor: BarberColors.soft,
      side: const BorderSide(color: BarberColors.line),
      onSelected: (_) => setState(() => chair = value),
    );
  }

  void _save() {
    if (!_canSave) return;
    Navigator.of(context).pop(WalkInRequest(
      // Keep the catalog order, like customer bookings.
      serviceIds: _chosen.map((s) => s.id).toList(),
      name: name.text.trim(),
      phone: phone.text.trim(),
      chair: chair,
    ));
  }

  InputDecoration _field(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        hintStyle: barberText(14, color: BarberColors.muted),
        prefixIcon: Icon(icon, size: 19, color: BarberColors.muted),
        counterText: '',
        filled: true,
        fillColor: BarberColors.soft,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
      );

  @override
  Widget build(BuildContext context) {
    final chairs = widget.totalChairs == 1
        ? 'Chair free'
        : '${widget.freeChairs} of ${widget.totalChairs} chairs free';

    return Padding(
      // Lift the sheet above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Container(
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(color: BarberColors.line, borderRadius: BorderRadius.circular(2)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('ADD WALK-IN', style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
                      const SizedBox(height: 4),
                      Text('${widget.dayLabel} at ${widget.timeLabel}',
                          style: barberText(20, weight: FontWeight.w700, spacing: -0.3)),
                      const SizedBox(height: 3),
                      Text('$chairs · ${widget.freeMinutes} min free from ${widget.timeLabel}',
                          style: barberText(12.5, color: BarberColors.muted)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Services and the optional details scroll; the button stays put.
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.barbers.isNotEmpty) ...[
                          Text('Barber', style: barberText(13, weight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _barberChip('Any free', null),
                              for (final b in widget.barbers) _barberChip(b.name, b.chair),
                            ],
                          ),
                          const SizedBox(height: 14),
                        ],
                        Text('Services', style: barberText(13, weight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        for (final s in widget.services) _serviceRow(s),
                        const SizedBox(height: 14),
                        Text('Customer (optional)', style: barberText(13, weight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: name,
                          maxLength: 60,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          style: barberText(14.5, weight: FontWeight.w600),
                          decoration: _field('Name — leave blank for "Walk-in"', Icons.person_outline),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: phone,
                          maxLength: 20,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
                          style: barberText(14.5, weight: FontWeight.w600),
                          decoration: _field('Phone', Icons.call_outlined),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

                // Total and save
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  decoration: const BoxDecoration(border: Border(top: BorderSide(color: BarberColors.line))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_limit != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text('$_limit.',
                              style: barberText(12.5, weight: FontWeight.w600, color: BarberColors.red, height: 1.35)),
                        )
                      else if (picked.isNotEmpty && !_fits)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            'These services need ${reservedMinutesFor(_minutes)} min, but only '
                            '${widget.freeMinutes} min are free from ${widget.timeLabel}. '
                            'Pick fewer services or another time.',
                            style: barberText(12.5, weight: FontWeight.w600, color: BarberColors.red, height: 1.35),
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              picked.isEmpty ? 'Pick at least one service' : '$_minutes min',
                              style: barberText(13, color: BarberColors.muted),
                            ),
                          ),
                          Text(formatRupees(_total), style: barberText(18, weight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      BarberButton(
                        label: 'Add walk-in',
                        icon: Icons.person_add_alt_1_outlined,
                        expand: true,
                        onPressed: _canSave ? _save : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // One service with its tick box, length and the salon's price.
  Widget _serviceRow(CatalogService s) {
    final on = picked.contains(s.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => setState(() => on ? picked.remove(s.id) : picked.add(s.id)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: on ? const Color(0xFFF1F8F4) : Colors.white,
            border: Border.all(color: on ? BarberColors.green : BarberColors.line),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              Icon(on ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 21, color: on ? BarberColors.green : BarberColors.muted),
              const SizedBox(width: 10),
              // Name with its time underneath, so long names have room.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name, style: barberText(14, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('${minutesFor(s, widget.durations)} min', style: barberText(12, color: BarberColors.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(formatRupees(priceFor(s, widget.prices)), style: barberText(13.5, weight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
