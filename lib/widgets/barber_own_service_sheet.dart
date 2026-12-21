// Form to add, edit or delete a service the salon made itself.
// Opened from the Services tab.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/barber_theme.dart';
import '../constants/customer/customer_service_catalog.dart';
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
            child: const Text('Delete', style: TextStyle(color: BarberColors.red)),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      Navigator.pop(context, OwnServiceResult(service, delete: true));
    }
  }

  InputDecoration _field({String? hint, String? prefix, String? suffix, String? error}) => InputDecoration(
        hintText: hint,
        hintStyle: barberText(14.5, color: BarberColors.muted),
        prefixText: prefix,
        suffixText: suffix,
        errorText: error,
        errorMaxLines: 2,
        filled: true,
        fillColor: BarberColors.soft,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 7),
        child: Text(text, style: barberText(13, weight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Lift the sheet above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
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
                    style: barberText(11, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.4)),
                const SizedBox(height: 4),
                Text(_isNew ? 'Add a service' : 'Edit service',
                    style: barberText(20, weight: FontWeight.w800, spacing: -0.3)),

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
                  style: barberText(15, weight: FontWeight.w600),
                  decoration: _field(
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
                  style: barberText(15, weight: FontWeight.w600),
                  decoration: _field(
                    suffix: 'min',
                    error: _minutesOk ? null : 'Enter $minServiceMinutes to $maxServiceMinutes minutes',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  children: [
                    for (final length in _lengths)
                      ChoiceChip(
                        label: Text('$length'),
                        selected: _minutes == length,
                        showCheckmark: false,
                        selectedColor: BarberColors.mint,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: BarberColors.line),
                        labelStyle: barberText(13, weight: FontWeight.w700),
                        onSelected: (_) => setState(() => minutes.text = '$length'),
                      ),
                  ],
                ),

                _label('Price'),
                TextField(
                  key: const Key('service-price'),
                  controller: price,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                  onChanged: (_) => setState(() {}),
                  style: barberText(15, weight: FontWeight.w600),
                  decoration: _field(
                    prefix: 'Rs. ',
                    // No error before the owner has typed a price.
                    error: price.text.isEmpty || _priceOk
                        ? null
                        : 'Enter ${formatRupees(minServicePrice)} to ${formatRupees(maxServicePrice)}',
                  ),
                ),
                const SizedBox(height: 20),
                BarberButton(
                  label: _isNew ? 'Add service' : 'Save changes',
                  expand: true,
                  onPressed: _canSave ? _save : null,
                ),
                if (!_isNew)
                  TextButton.icon(
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline, size: 18, color: BarberColors.red),
                    label: Text('Delete service',
                        style: barberText(13.5, weight: FontWeight.w700, color: BarberColors.red)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
