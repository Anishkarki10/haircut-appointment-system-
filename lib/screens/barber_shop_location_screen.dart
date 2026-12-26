import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/shared/user_model.dart';
import '../repo/shared/shop_repo.dart';
import '../viewmodel/shared/shop_view_model.dart';
import '../viewmodel/shared/user_view_model.dart';
import '../widgets/shared/app_message.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_toast.dart';
import '../widgets/barber_top_bar.dart';

/// Barber: put the shop on the customer map.
///
/// The barber places the pin by tapping the map, or starts from their
/// device's GPS reading and then corrects it. Nothing is published until the
/// barber confirms the pin and address on a preview. Pops `true` when saved.
class BarberShopLocationScreen extends StatefulWidget {
  const BarberShopLocationScreen({super.key, required this.barber});
  final UserModel barber;

  @override
  State<BarberShopLocationScreen> createState() => _BarberShopLocationScreenState();
}

/// One GPS reading of where the phone is (not necessarily the shop).
class _DeviceFix {
  const _DeviceFix(this.point, this.accuracyMeters, {this.reduced = false, this.lastKnown = false});
  final LatLng point;
  final double accuracyMeters; // radius of the 68% confidence circle
  final bool reduced; // the user only allowed "approximate" location
  final bool lastKnown; // an older cached reading, used after a timeout
}

class _BarberShopLocationScreenState extends State<BarberShopLocationScreen> {
  // Only where the map opens when there is no pin yet. Never saved.
  static const _kathmandu = LatLng(27.7172, 85.3240);
  // Readings worse than this are treated as approximate.
  static const _goodAccuracyMeters = 30.0;
  static const _osmTiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _userAgent = 'kapaltime.haircut_appointment_booking_system';

  final mapController = MapController();
  late final address = TextEditingController(text: widget.barber.address);

  LatLng? pin; // the shop pin the barber chose
  bool draggingPin = false; // a finger is moving the pin
  LatLng? savedPin; // what is published now, to spot unsaved changes
  _DeviceFix? device; // last GPS reading, shown as a blue dot and circle
  bool locating = false;
  bool loadingSaved = false;
  bool tileError = false;

  @override
  void initState() {
    super.initState();
    final shops = context.read<ShopViewModel>();
    if (shops.myShopLoaded) {
      _useSaved(shops);
    } else {
      // Opened before the listing was read: fetch it so an existing pin shows.
      loadingSaved = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadSaved());
    }
  }

  @override
  void dispose() {
    address.dispose();
    mapController.dispose();
    super.dispose();
  }

  // Start from the published pin and address, if the barber has one.
  void _useSaved(ShopViewModel shops) {
    final shop = shops.myShop;
    if (shop == null || !isValidShopPoint(shop.latitude, shop.longitude)) return;
    savedPin = LatLng(shop.latitude, shop.longitude);
    pin ??= savedPin;
    if (shop.address.isNotEmpty) address.text = shop.address;
  }

  Future<void> _loadSaved() async {
    final shops = context.read<ShopViewModel>();
    await shops.loadMyShop(widget.barber.id);
    if (!mounted) return;
    final hadPin = pin != null;
    setState(() {
      loadingSaved = false;
      _useSaved(shops);
    });
    if (!hadPin && pin != null) _moveTo(pin!, 17);
    if (shops.error != null) {
      showBarberToast(context, 'Could not load your saved location. ${AppMessage.friendlyError(shops.error)}');
    }
  }

  void _moveTo(LatLng point, [double? zoom]) {
    try {
      mapController.move(point, zoom ?? mapController.camera.zoom);
    } catch (_) {
      // The map is not on screen yet; it opens at the right place anyway.
    }
  }

  void _zoom(double by) {
    try {
      final camera = mapController.camera;
      mapController.move(camera.center, (camera.zoom + by).clamp(3.0, 19.0));
    } catch (_) {}
  }

  // ---- Device location -------------------------------------------------

  /// Ask for foreground location only, then read the phone's position.
  /// The result only *suggests* a pin; the barber still checks and confirms it.
  Future<void> _useMyLocation() async {
    if (locating) return;
    setState(() => locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _locationProblem('Location is turned off on this device.',
            action: 'Settings', onAction: Geolocator.openLocationSettings);
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _locationProblem('Location permission is blocked for KapalTime.',
            action: 'App settings', onAction: Geolocator.openAppSettings);
        return;
      }
      if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
        _locationProblem('Location permission was not given. You can still tap the map to place your pin.');
        return;
      }

      final reduced = await Geolocator.getLocationAccuracy() == LocationAccuracyStatus.reduced;
      _DeviceFix fix;
      try {
        final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            timeLimit: Duration(seconds: 20),
          ),
        );
        fix = _DeviceFix(LatLng(p.latitude, p.longitude), p.accuracy, reduced: reduced);
      } on TimeoutException {
        // No fresh fix in time (often indoors): fall back to the last reading.
        final last = await Geolocator.getLastKnownPosition();
        if (last == null) {
          _locationProblem('Could not get a GPS reading. Move near a window or tap the map instead.');
          return;
        }
        fix = _DeviceFix(LatLng(last.latitude, last.longitude), last.accuracy,
            reduced: reduced, lastKnown: true);
      }
      if (!mounted) return;
      if (!isValidShopPoint(fix.point.latitude, fix.point.longitude)) {
        _locationProblem('The device returned an invalid location. Tap the map to place your pin.');
        return;
      }
      setState(() {
        device = fix;
        pin = fix.point; // a suggestion only — saving still needs confirmation
      });
      // Zoom in close so the barber can check the pin against the street.
      _moveTo(fix.point, _isApproximate(fix) ? 16 : 18);
    } on LocationServiceDisabledException {
      _locationProblem('Location is turned off on this device.',
          action: 'Settings', onAction: Geolocator.openLocationSettings);
    } on PermissionDeniedException {
      _locationProblem('Location permission was not given. You can still tap the map to place your pin.');
    } catch (_) {
      _locationProblem('Could not read your location. Tap the map to place your pin instead.');
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  bool _isApproximate(_DeviceFix fix) =>
      fix.reduced || fix.lastKnown || fix.accuracyMeters > _goodAccuracyMeters;

  void _locationProblem(String message, {String? action, Future<bool> Function()? onAction}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: BarberColors.ink,
        content: Text(message, style: barberText(13, color: Colors.white)),
        action: action == null
            ? null
            : SnackBarAction(label: action, textColor: BarberColors.mint, onPressed: () => onAction?.call()),
      ));
  }

  // ---- Saving -----------------------------------------------------------

  Future<void> _review() async {
    FocusScope.of(context).unfocus();
    final point = pin;
    final text = address.text.trim();
    if (point == null) {
      showBarberToast(context, 'Tap the map on your salon to place the pin');
      return;
    }
    if (!isValidShopPoint(point.latitude, point.longitude)) {
      showBarberToast(context, 'That pin is not a valid location. Place it again.');
      return;
    }
    if (text.length < 5 || text.length > 500) {
      showBarberToast(context, 'Enter your full salon address');
      return;
    }
    if (widget.barber.shopName.trim().isEmpty) {
      showBarberToast(context, 'Your account has no salon name');
      return;
    }
    final fix = device;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ConfirmSheet(
        shopName: widget.barber.shopName,
        address: text,
        point: point,
        gpsWarning: fix != null && point == fix.point && _isApproximate(fix),
      ),
    );
    if (confirmed == true && mounted) await _save(point, text);
  }

  Future<void> _save(LatLng point, String text) async {
    final vm = context.read<ShopViewModel>();
    // Publish with the latest profile (services, accepting clients, ...).
    final barber = context.read<UserViewModel>().users ?? widget.barber;
    // Coordinates are passed exactly as picked; nothing is rounded.
    final ok = await vm.saveMyShop(barber,
        address: text, latitude: point.latitude, longitude: point.longitude);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      showBarberToast(context, AppMessage.friendlyError(vm.error));
    }
  }

  Future<void> _remove() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove your salon from the map?', style: barberText(17, weight: FontWeight.w700)),
        content: Text('Customers will no longer find your salon. You can add it again at any time.',
            style: barberText(14, color: BarberColors.muted, height: 1.4)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Remove', style: barberText(14, weight: FontWeight.w700, color: BarberColors.red)),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final vm = context.read<ShopViewModel>();
    final ok = await vm.deleteMyShop(widget.barber.id);
    if (!mounted) return;
    if (ok) {
      showBarberToast(context, 'Your salon was removed from the map');
      Navigator.pop(context);
    } else {
      showBarberToast(context, AppMessage.friendlyError(vm.error));
    }
  }

  // ---- UI ---------------------------------------------------------------

  // Move the pin by how far the finger moved on screen.
  void _dragPin(PointerMoveEvent details) {
    final current = pin;
    if (current == null || !draggingPin) return;
    final camera = mapController.camera;
    final moved = camera.screenOffsetToLatLng(camera.latLngToScreenOffset(current) + details.delta);
    setState(() => pin = moved);
  }

  Widget _mapButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(side: BorderSide(color: BarberColors.line)),
      child: IconButton(
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, size: 20, color: BarberColors.ink),
        onPressed: onTap,
      ),
    );
  }

  Widget _map() {
    final fix = device;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 340,
        child: Stack(
          children: [
            FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: pin ?? _kathmandu,
                initialZoom: pin == null ? 13 : 17,
                minZoom: 3,
                maxZoom: 19,
                backgroundColor: const Color(0xFFEAF0E9),
                // While the pin is held, the map stays still so the pin moves.
                interactionOptions: InteractionOptions(
                  flags: draggingPin ? InteractiveFlag.none : InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                // Tap (or long-press) exactly where the shop is to move the pin.
                onTap: (_, point) => setState(() => pin = point),
                onLongPress: (_, point) => setState(() => pin = point),
              ),
              children: [
                TileLayer(
                  urlTemplate: _osmTiles,
                  userAgentPackageName: _userAgent,
                  maxNativeZoom: 19,
                  errorTileCallback: (_, _, _) {
                    if (!tileError && mounted) setState(() => tileError = true);
                  },
                ),
                // How far off the GPS reading may be.
                if (fix != null)
                  CircleLayer(circles: [
                    CircleMarker(
                      point: fix.point,
                      radius: fix.accuracyMeters,
                      useRadiusInMeter: true,
                      color: const Color(0xFF2F6FDB).withValues(alpha: 0.12),
                      borderColor: const Color(0xFF2F6FDB).withValues(alpha: 0.5),
                      borderStrokeWidth: 1,
                    ),
                  ]),
                MarkerLayer(markers: [
                  if (fix != null)
                    Marker(
                      point: fix.point,
                      width: 18,
                      height: 18,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF2F6FDB),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                      ),
                    ),
                  if (pin != null)
                    Marker(
                      point: pin!,
                      width: 48,
                      height: 48,
                      alignment: Alignment.topCenter, // the tip of the pin is the spot
                      // US33: drag the pin to fine-tune it.
                      child: Semantics(
                        label: 'Shop pin. Drag to move it.',
                        // Raw finger events: the map's own drag would win
                        // over a normal drag gesture.
                        child: Listener(
                          key: const Key('shop-pin'),
                          onPointerDown: (_) => setState(() => draggingPin = true),
                          onPointerMove: _dragPin,
                          onPointerUp: (_) => setState(() => draggingPin = false),
                          onPointerCancel: (_) => setState(() => draggingPin = false),
                          child: AnimatedScale(
                            scale: draggingPin ? 1.2 : 1,
                            alignment: Alignment.bottomCenter,
                            duration: const Duration(milliseconds: 120),
                            child: const Icon(Icons.location_on, size: 48, color: BarberColors.green),
                          ),
                        ),
                      ),
                    ),
                ]),
                // OpenStreetMap requires visible attribution.
                const SimpleAttributionWidget(
                  source: Text('OpenStreetMap contributors'),
                  alignment: Alignment.bottomLeft,
                ),
              ],
            ),
            Positioned(
              right: 8,
              top: 8,
              child: Column(
                children: [
                  _mapButton(Icons.add, 'Zoom in', () => _zoom(1)),
                  const SizedBox(height: 6),
                  _mapButton(Icons.remove, 'Zoom out', () => _zoom(-1)),
                  if (pin != null) ...[
                    const SizedBox(height: 6),
                    _mapButton(Icons.center_focus_strong, 'Centre on pin', () => _moveTo(pin!)),
                  ],
                ],
              ),
            ),
            if (loadingSaved)
              const Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: LinearProgressIndicator(minHeight: 3, color: BarberColors.green),
              ),
          ],
        ),
      ),
    );
  }

  // What the barber should know about the pin right now.
  Widget _pinStatus() {
    final fix = device;
    Widget line(IconData icon, String text, Color color) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Expanded(child: Text(text, style: barberText(12, color: color, height: 1.35))),
          ]),
        );

    final lines = <Widget>[
      line(
        Icons.place_outlined,
        pin == null
            ? 'No pin yet — tap your salon on the map, or use your location.'
            : draggingPin
            ? 'Moving the pin…'
            : 'Pin: ${pin!.latitude.toStringAsFixed(6)}, ${pin!.longitude.toStringAsFixed(6)}'
                '${savedPin != null && pin != savedPin ? '  ·  not saved yet' : ''}',
        BarberColors.muted,
      ),
    ];
    if (fix != null) {
      final where = fix.lastKnown ? 'Last known location' : 'Your location';
      final accuracy = '±${fix.accuracyMeters.round()} m';
      if (_isApproximate(fix)) {
        lines.add(line(
          Icons.gps_not_fixed,
          '$where is approximate ($accuracy${fix.reduced ? ', precise location is off' : ''}). '
              'Zoom in and drag the pin to your exact salon entrance.',
          BarberColors.amber,
        ));
      } else {
        lines.add(line(Icons.gps_fixed,
            '$where: $accuracy. Check the pin is on your salon, then drag it or tap to adjust.', BarberColors.green));
      }
    }
    if (tileError) {
      lines.add(line(Icons.wifi_off, 'Some map tiles could not load. Check your internet connection.',
          BarberColors.red));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: lines);
  }

  @override
  Widget build(BuildContext context) {
    final shops = context.watch<ShopViewModel>();
    final accepting =
        context.watch<UserViewModel>().users?.acceptingClients ?? widget.barber.acceptingClients;
    final shopName = widget.barber.shopName.isEmpty ? 'your salon' : widget.barber.shopName;

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  const BarberTopBar(title: 'Salon location'),
                  const SizedBox(height: 8),
                  Semantics(
                    header: true,
                    child: Text('ON THE MAP',
                        style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
                  ),
                  const SizedBox(height: 6),
                  Text('Help customers find $shopName',
                      style: barberText(22, weight: FontWeight.w700, spacing: -0.4, height: 1.2)),
                  const SizedBox(height: 6),
                  Text('Zoom in and tap the exact spot of your salon entrance. '
                      'If you are at the salon now, start from your current location.',
                      style: barberText(13.5, color: BarberColors.muted, height: 1.45)),
                  const SizedBox(height: 16),

                  // The map, the location button and what to know about the pin, in one card.
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: BarberColors.line),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _map(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
                          child: _pinStatus(),
                        ),
                        BarberButton(
                          label: locating ? 'Finding your location...' : 'Use my current location',
                          icon: Icons.my_location,
                          variant: BarberButtonVariant.secondary,
                          expand: true,
                          onPressed: locating ? null : _useMyLocation,
                        ),
                      ],
                    ),
                  ),

                  const BarberSectionRow('Shop address'),
                  TextField(
                    controller: address,
                    textCapitalization: TextCapitalization.words,
                    maxLines: 3,
                    minLines: 1,
                    maxLength: 500,
                    style: barberText(14.5, weight: FontWeight.w500),
                    decoration: InputDecoration(
                      hintText: 'e.g. Boudha Stupa Marg, near the north gate, Kathmandu',
                      hintStyle: barberText(14, color: BarberColors.muted),
                      helperText: 'Include the street and a landmark customers will recognise.',
                      helperStyle: barberText(11.5, color: BarberColors.muted),
                      helperMaxLines: 2,
                      prefixIcon: const Icon(Icons.place_outlined, size: 19, color: BarberColors.muted),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: BarberColors.line),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: BarberColors.green, width: 1.5),
                      ),
                    ),
                  ),
                  if (!accepting)
                    Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: BarberColors.cream, borderRadius: BorderRadius.circular(14)),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.visibility_off_outlined, size: 18, color: BarberColors.amber),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'You are not accepting new clients, so customers will not see your salon '
                              'until you turn it back on in your profile.',
                              style: barberText(12.5, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (shops.myShop != null) ...[
                    const SizedBox(height: 14),
                    Center(
                      child: TextButton.icon(
                        onPressed: shops.saving ? null : _remove,
                        icon: const Icon(Icons.location_off_outlined, size: 18, color: BarberColors.red),
                        label: Text('Remove my salon from the map',
                            style: barberText(13.5, weight: FontWeight.w600, color: BarberColors.red)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
              child: BarberButton(
                label: shops.saving ? 'Saving...' : 'Review and save',
                expand: true,
                onPressed: shops.saving ? null : _review,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Last check before publishing: a close-up of the pin with the address, so
/// a GPS reading or a stray tap is never published by accident.
class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.shopName,
    required this.address,
    required this.point,
    required this.gpsWarning,
  });
  final String shopName;
  final String address;
  final LatLng point;
  final bool gpsWarning;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
      child: SafeArea(
        top: false,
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
            Text('CHECK THE PIN',
                style: barberText(11, weight: FontWeight.w600, color: BarberColors.green, spacing: 1.2)),
            const SizedBox(height: 4),
            Text('Is this your salon?', style: barberText(20, weight: FontWeight.w700, spacing: -0.3)),
            const SizedBox(height: 4),
            Text('Customers will be directed to this exact pin.',
                style: barberText(13, color: BarberColors.muted)),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 180,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: point,
                    initialZoom: 18,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: _BarberShopLocationScreenState._osmTiles,
                      userAgentPackageName: _BarberShopLocationScreenState._userAgent,
                      maxNativeZoom: 19,
                    ),
                    MarkerLayer(markers: [
                      Marker(
                        point: point,
                        width: 44,
                        height: 44,
                        alignment: Alignment.topCenter,
                        child: const Icon(Icons.location_on, size: 44, color: BarberColors.green),
                      ),
                    ]),
                    const SimpleAttributionWidget(
                      source: Text('OpenStreetMap contributors'),
                      alignment: Alignment.bottomLeft,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Name and address, like the salon card customers see.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: BarberColors.mint, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.storefront_outlined, size: 18, color: BarberColors.green),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(shopName, style: barberText(15, weight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(address, style: barberText(13, color: BarberColors.ink, height: 1.35)),
                      const SizedBox(height: 3),
                      Text('${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
                          style: barberText(11.5, color: BarberColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
            if (gpsWarning)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: BarberColors.cream, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.gps_not_fixed, size: 18, color: BarberColors.amber),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                          'This pin came from an approximate GPS reading. Go back and tap your exact salon if it is off.',
                          style: barberText(12.5, height: 1.4)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            BarberButton(
              label: 'Confirm and publish',
              icon: Icons.check,
              expand: true,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: 8),
            BarberButton(
              label: 'Adjust the pin',
              variant: BarberButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
  }
}
