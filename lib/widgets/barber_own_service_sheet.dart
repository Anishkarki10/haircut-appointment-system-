// Form to add, edit or delete a service the salon made itself.
// Opened from the Services tab.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/barber_theme.dart';
import '../constants/service_catalog.dart';
import 'barber_button.dart';

// What the owner chose. The screen saves it.
class OwnServiceResult {
  const OwnServiceResult(this.service, {this.delete = false});
  final CatalogService service;
  final bool delete;
}

class BarberOwnServiceSheet extends StatefulWidget {
  const BarberOwnServiceSheet({super.key, this.service, required this.takenNames});

  // The service being edited, or null to add a new one.
  final CatalogService? service;
  // Names of the salon's other services, so two can't look the same.
  final List<String> takenNames;

  @override
  State<BarberOwnServiceSheet> createState() => _BarberOwnServiceSheetState();
}

class _BarberOwnServiceSheetState extends State<BarberOwnServiceSheet> {
  late final name = TextEditingController(text: widget.service?.name ?? '');
  late final minutes = TextEditingController(text: '${widget.service?.minutes ?? 30}');
  late final price = TextEditingController(text: widget.service == null ? '' : '${widget.service!.price}');

  static const _lengths = [15, 30, 45, 60, 90, 120];

  bool get _isNew => widget.service == null;
  String get _name => name.text.trim();
  int? get _minutes => int.tryParse(minutes.text);
  int? get _price => int.tryParse(price.text);

  bool get _nameTaken =>
      widget.takenNames.any((n) => n.trim().toLowerCase() == _name.toLowerCase());
  bool get _minutesOk =>
      _minutes != null && _minutes! >= minServiceMinutes && _minutes! <= maxServiceMinutes;
  bool get _priceOk =>
      _price != null && _price! >= minServicePrice && _price! <= maxServicePrice;

  bool get _changed =>
      _isNew ||
      _name != widget.service!.name ||
      _minutes != widget.service!.minutes ||
      _price != widget.service!.price;
  bool get _canSave => _name.isNotEmpty && !_nameTaken && _minutesOk && _priceOk && _changed;

  @override
  void dispose() {
    name.dispose();
    minutes.dispose();
    price.dispose();
    super.dispose();
  }

  void _save() {
    if (!_canSave) return;
    final id = widget.service?.id ?? newOwnServiceId();
    Navigator.pop(context, OwnServiceResult(CatalogService(id, _name, _minutes!, _price!)));
  }

  Future<void> _delete() async {
    final service = widget.service!;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${service.name}?'),
        content: const Text('Customers can no longer book it. Bookings already made are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep it')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: BarberColors.red)),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      Navigator.pop(context, OwnServiceResult(service, delete: true));
    }
  }

  InputDecoration _field({required IconData icon, String? hint, String? prefix, String? suffix, String? error}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: barberText(14, color: BarberColors.muted),
        prefixIcon: Icon(icon, size: 19, color: BarberColors.muted),
        prefixText: prefix,
        suffixText: suffix,
        errorText: error,
        errorMaxLines: 2,
        filled: true,
        fillColor: BarberColors.soft,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
      );

  // Same label as the barber sheet, with the gap above and below built in.
  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(text, style: barberText(13, weight: FontWeight.w700)),
      );

  // One length as a toggle. Green means it's the time chosen.
  Widget _lengthButton(int length) {
    final chosen = _minutes == length;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2.5),
        child: Tooltip(
          message: '$length minutes',
          child: Semantics(
            button: true,
            selected: chosen,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => minutes.text = '$length'),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: chosen ? BarberColors.green : BarberColors.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('$length',
                      style: barberText(13, weight: FontWeight.w600, color: chosen ? BarberColors.onGreen : BarberColors.ink)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Lift the sheet above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: BarberColors.surface, borderRadius: BorderRadius.circular(22)),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(color: BarberColors.line, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 14),
                Text('YOUR SERVICE',
                    style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
                const SizedBox(height: 4),
                Text(_isNew ? 'Add a service' : 'Edit service',
                    style: barberText(20, weight: FontWeight.w700, spacing: -0.3)),
                const SizedBox(height: 4),
                Text('Customers see the name, time and price when they book.',
                    style: barberText(12.5, color: BarberColors.muted, height: 1.4)),

                _label('Name'),
                TextField(
                  key: const Key('service-name'),
                  controller: name,
                  autofocus: _isNew,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    // The rules don't allow "|" in a name.
                    FilteringTextInputFormatter.deny('|'),
                    // Count like the rules do; one Nepali letter can be several characters.
                    TextInputFormatter.withFunction((oldValue, newValue) =>
                        newValue.text.length <= maxOwnServiceName ? newValue : oldValue),
                  ],
                  onChanged: (_) => setState(() {}),
                  style: barberText(14.5, weight: FontWeight.w600),
                  decoration: _field(
                    icon: Icons.content_cut,
                    hint: 'For example, Keratin treatment',
                    error: _nameTaken ? 'You already have a service with this name' : null,
                  ),
                ),

                _label('How long it takes'),
                TextField(
                  key: const Key('service-minutes'),
                  controller: minutes,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                  onChanged: (_) => setState(() {}),
                  style: barberText(14.5, weight: FontWeight.w600),
                  decoration: _field(
                    icon: Icons.schedule,
                    suffix: 'min',
                    error: _minutesOk ? null : 'Enter $minServiceMinutes to $maxServiceMinutes minutes',
                  ),
                ),
                const SizedBox(height: 8),
                // Quick picks for the usual lengths, in one row like the day buttons on the barber sheet.
                Row(children: [for (final length in _lengths) _lengthButton(length)]),

                _label('Price'),
                TextField(
                  key: const Key('service-price'),
                  controller: price,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                  onChanged: (_) => setState(() {}),
                  style: barberText(14.5, weight: FontWeight.w600),
                  decoration: _field(
                    icon: Icons.payments_outlined,
                    prefix: 'Rs. ',
                    // No error before the owner has typed a price.
                    error: price.text.isEmpty || _priceOk
                        ? null
                        : 'Enter ${formatRupees(minServicePrice)} to ${formatRupees(maxServicePrice)}',
                  ),
                ),
                const SizedBox(height: 22),
                // Delete and save side by side, like the barber sheet.
                Row(
                  children: [
                    if (!_isNew) ...[
                      Expanded(
                        child: BarberButton(
                          label: 'Delete',
                          icon: Icons.delete_outline,
                          variant: BarberButtonVariant.secondary,
                          expand: true,
                          onPressed: _delete,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: BarberButton(
                        label: _isNew ? 'Add service' : 'Save',
                        icon: Icons.check,
                        expand: true,
                        onPressed: _canSave ? _save : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
