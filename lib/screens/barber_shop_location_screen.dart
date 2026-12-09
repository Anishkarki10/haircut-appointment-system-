import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/user_model.dart';
import '../viewmodel/shop_view_model.dart';
import '../widgets/app_message.dart';
import '../widgets/barber_toast.dart';
import '../widgets/barber_top_bar.dart';

/// Barber: put the shop on the customer map. Tap the map to place the pin,
/// confirm the address and save. Pops `true` when saved.
class BarberShopLocationScreen extends StatefulWidget {
  const BarberShopLocationScreen({super.key, required this.barber});
  final UserModel barber;

  @override
  State<BarberShopLocationScreen> createState() => _BarberShopLocationScreenState();
}

class _BarberShopLocationScreenState extends State<BarberShopLocationScreen> {
  static const _kathmandu = LatLng(27.7172, 85.3240);

  final mapController = MapController();
  late final address = TextEditingController(text: widget.barber.address);
  LatLng? pin;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    // Start from the published pin, if the barber already has one.
    final shop = context.read<ShopViewModel>().myShop;
    if (shop != null) {
      pin = LatLng(shop.latitude, shop.longitude);
      if (shop.address.isNotEmpty) address.text = shop.address;
    }
  }

  @override
  void dispose() {
    address.dispose();
    mapController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final point = pin;
    final text = address.text.trim();
    if (point == null) {
      showBarberToast(context, 'Tap the map to place your shop pin');
      return;
    }
    if (text.isEmpty || text.length > 500) {
      showBarberToast(context, 'Enter your shop address');
      return;
    }
    if (widget.barber.shopName.trim().isEmpty) {
      showBarberToast(context, 'Your account has no shop name');
      return;
    }
    final vm = context.read<ShopViewModel>();
    setState(() => saving = true);
    final ok = await vm.saveMyShop(widget.barber,
        address: text, latitude: point.latitude, longitude: point.longitude);
    if (!mounted) return;
    setState(() => saving = false);
    if (ok) {
      Navigator.pop(context, true);
    } else {
      showBarberToast(context, AppMessage.friendlyError(vm.error));
    }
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  const BarberTopBar(title: 'Shop location'),
                  Text('ON THE MAP',
                      style: barberText(11, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.6)),
                  const SizedBox(height: 8),
                  Text('Help customers find ${widget.barber.shopName.isEmpty ? 'your shop' : widget.barber.shopName}.',
                      style: barberText(26, weight: FontWeight.w800, spacing: -0.8, height: 1.15)),
                  const SizedBox(height: 8),
                  Text('Tap the map to place the pin on your shop. Customers see it on the Map tab.',
                      style: barberText(14, color: BarberColors.muted, height: 1.45)),
                  const SizedBox(height: 16),

                  // Map
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 300,
                      child: Stack(
                        children: [
                          FlutterMap(
                            mapController: mapController,
                            options: MapOptions(
                              initialCenter: pin ?? _kathmandu,
                              initialZoom: pin == null ? 13 : 16,
                              minZoom: 3,
                              maxZoom: 19,
                              backgroundColor: const Color(0xFFEAF0E9),
                              interactionOptions: const InteractionOptions(
                                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                              ),
                              onTap: (_, point) => setState(() => pin = point),
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName: 'kapaltime.haircut_appointment_booking_system',
                                maxNativeZoom: 19,
                              ),
                              if (pin != null)
                                MarkerLayer(markers: [
                                  Marker(
                                    point: pin!,
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.topCenter,
                                    child: const Icon(Icons.location_on, size: 44, color: BarberColors.green),
                                  ),
                                ]),
                            ],
                          ),
                          Positioned(
                            right: 8,
                            bottom: 6,
                            child: Text('© OpenStreetMap contributors',
                                style: barberText(10, color: BarberColors.ink)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pin == null
                        ? 'No pin yet — tap your shop on the map.'
                        : 'Pin: ${pin!.latitude.toStringAsFixed(5)}, ${pin!.longitude.toStringAsFixed(5)}',
                    style: barberText(11.5, color: BarberColors.muted),
                  ),
                  const SizedBox(height: 18),

                  // Address
                  Text('SHOP ADDRESS',
                      style: barberText(11, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.4)),
                  const SizedBox(height: 7),
                  TextField(
                    controller: address,
                    textCapitalization: TextCapitalization.words,
                    maxLines: 2,
                    minLines: 1,
                    style: barberText(15),
                    decoration: InputDecoration(
                      hintText: 'e.g. Thamel Marg, Kathmandu',
                      hintStyle: barberText(15, color: BarberColors.muted),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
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
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: BarberColors.green,
                    disabledBackgroundColor: BarberColors.green.withValues(alpha: 0.4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(saving ? 'Saving...' : 'Save location',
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
