import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_image_slot.dart';
import '../widgets/barber_toast.dart';

class BarberEditServicesScreen extends StatefulWidget {
  const BarberEditServicesScreen({super.key});

  @override
  State<BarberEditServicesScreen> createState() => _BarberEditServicesScreenState();
}

class _ServiceItem {
  _ServiceItem(this.name, this.minutes, this.price);
  String name;
  int minutes;
  int price;
}

class _BarberEditServicesScreenState extends State<BarberEditServicesScreen> {
  final List<_ServiceItem> services = [
    _ServiceItem('Classic cut', 30, 22),
    _ServiceItem('Skin fade', 45, 26),
    _ServiceItem('Beard trim', 20, 14),
  ];

  Future<void> _openEditor([int? index]) async {
    final existing = index == null ? null : services[index];
    final result = await showModalBottomSheet<_EditResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ServiceEditorSheet(service: existing),
    );
    if (result == null || !mounted) return;

    setState(() {
      if (result.delete && index != null) {
        services.removeAt(index);
      } else if (index == null) {
        services.add(result.service!);
      } else {
        services[index] = result.service!;
      }
    });
    showBarberToast(
      context,
      result.delete
          ? '${existing!.name} removed'
          : index == null
          ? '${result.service!.name} added'
          : '${result.service!.name} updated',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 40),
          children: [
            const BarberBrandHeader(),
            const BarberHeading(
              eyebrow: 'YOUR BUSINESS',
              title: 'Services',
              copy: 'Keep your menu short and clear.',
            ),

            // Service list (manage-list)
            for (var i = 0; i < services.length; i++)
              Container(
                constraints: const BoxConstraints(minHeight: 68),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: BarberColors.line))),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(services[i].name, style: barberText(15, weight: FontWeight.w800)),
                          const SizedBox(height: 3),
                          Text('${services[i].minutes} min', style: barberText(12, color: BarberColors.muted)),
                        ],
                      ),
                    ),
                    Text('£${services[i].price}', style: barberText(15, weight: FontWeight.w800)),
                    const SizedBox(width: 10),
                    BarberIconButton(
                      icon: Icons.settings_outlined,
                      size: 36,
                      tooltip: 'Edit ${services[i].name}',
                      onPressed: () => _openEditor(i),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            BarberButton(
              label: 'Add service',
              icon: Icons.add,
              variant: BarberButtonVariant.secondary,
              expand: true,
              onPressed: () => _openEditor(),
            ),

            // Shop profile (mini-shop)
            const BarberSectionRow('Shop profile'),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: BarberColors.line),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  // 🖼 Shop photo – set assetPath to your image.
                  const BarberImageSlot(assetPath: null, width: 64, height: 60),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('North & Co.', style: barberText(14, weight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text('18 Camden High Street', style: barberText(12, color: BarberColors.muted)),
                      ],
                    ),
                  ),
                  BarberButton(label: 'Edit', variant: BarberButtonVariant.quiet, onPressed: () {}),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditResult {
  _EditResult.save(this.service) : delete = false;
  _EditResult.remove()
      : service = null,
        delete = true;
  final _ServiceItem? service;
  final bool delete;
}

/// Bottom sheet for adding or modifying a service.
class _ServiceEditorSheet extends StatefulWidget {
  const _ServiceEditorSheet({this.service});
  final _ServiceItem? service;

  @override
  State<_ServiceEditorSheet> createState() => _ServiceEditorSheetState();
}

class _ServiceEditorSheetState extends State<_ServiceEditorSheet> {
  late final _name = TextEditingController(text: widget.service?.name ?? '');
  late final _minutes = TextEditingController(text: widget.service?.minutes.toString() ?? '30');
  late final _price = TextEditingController(text: widget.service?.price.toString() ?? '');

  bool get _valid =>
      _name.text.trim().isNotEmpty && int.tryParse(_minutes.text) != null && int.tryParse(_price.text) != null;

  @override
  void dispose() {
    _name.dispose();
    _minutes.dispose();
    _price.dispose();
    super.dispose();
  }

  Widget _field(String label, TextEditingController c, IconData icon, {bool number = false, String? suffix}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: barberText(12, weight: FontWeight.w800, color: BarberColors.muted)),
          const SizedBox(height: 7),
          TextField(
            controller: c,
            onChanged: (_) => setState(() {}),
            keyboardType: number ? TextInputType.number : TextInputType.text,
            style: barberText(15),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, size: 18, color: BarberColors.muted),
              suffixText: suffix,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: BarberColors.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: BarberColors.green, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.service != null;
    return Container(
      margin: const EdgeInsets.all(12),
      padding: EdgeInsets.fromLTRB(21, 25, 21, 18 + MediaQuery.of(context).viewInsets.bottom),
      decoration: BoxDecoration(color: BarberColors.paper, borderRadius: BorderRadius.circular(23)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BarberHeading(
              eyebrow: isEdit ? 'EDIT SERVICE' : 'NEW SERVICE',
              title: isEdit ? widget.service!.name : 'Add a service',
              copy: 'Customers see the name, length and price when booking.',
            ),
            _field('Service name', _name, Icons.content_cut),
            Row(
              children: [
                Expanded(child: _field('Duration', _minutes, Icons.schedule, number: true, suffix: 'min')),
                const SizedBox(width: 12),
                Expanded(child: _field('Price (£)', _price, Icons.payments_outlined, number: true)),
              ],
            ),
            const SizedBox(height: 6),
            BarberButton(
              label: isEdit ? 'Save changes' : 'Add service',
              expand: true,
              onPressed: _valid
                  ? () => Navigator.pop(
                context,
                _EditResult.save(_ServiceItem(
                  _name.text.trim(),
                  int.parse(_minutes.text),
                  int.parse(_price.text),
                )),
              )
                  : null,
            ),
            if (isEdit) ...[
              const SizedBox(height: 6),
              BarberButton(
                label: 'Remove service',
                variant: BarberButtonVariant.quiet,
                onPressed: () => Navigator.pop(context, _EditResult.remove()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
