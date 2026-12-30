// Used by Customer · Map · Location Picker.
// Returns a selected pin to Discover without changing the device location.
// Lets the customer choose a location on the map and return it to Discover.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:url_launcher/url_launcher.dart';

import '../../../constants/app_colors.dart';
import '../../../constants/customer_map_constants.dart';
import '../../../widgets/customer/map/customer_map_canvas.dart';
import '../../../model/shop_model.dart';
import '../../../utils/customer/customer_place_search.dart';
import '../../../widgets/customer/map/customer_map_search_sheet.dart';

// A null route result means Cancel. A choice without a pin means GPS.
class CustomerLocationChoice {
  const CustomerLocationChoice.gps() : pin = null;
  const CustomerLocationChoice.pinned(CustomerPlace place) : pin = place;

  final CustomerPlace? pin;
}

class CustomerMapLocationPickerScreen extends StatefulWidget {
  const CustomerMapLocationPickerScreen({
    super.key,
    required this.shops,
    required this.deviceLocation,
    required this.pin,
  });

  final List<ShopModel> shops;
  final LatLng? deviceLocation;
  final CustomerPlace? pin;

  @override
  State<CustomerMapLocationPickerScreen> createState() => _CustomerMapLocationPickerScreenState();
}

class _CustomerMapLocationPickerScreenState extends State<CustomerMapLocationPickerScreen> {
  final _map = MapController();
  late final LatLng _start = widget.pin?.point ??
      widget.deviceLocation ?? CustomerMapConstants.kathmandu;
  late CustomerPlace? _place = widget.pin;
  bool _ready = false;
  bool _tileError = false;
  int _tileVersion = 0;

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    _map.dispose();
    super.dispose();
  }

  // Moves the map camera to the chosen point.
  void _move(LatLng point, {CustomerPlace? place}) {
    if (!_ready) return;
    _map.move(point, place == null ? _map.camera.zoom : 15.0);
    setState(() => _place = place);
  }

  // Opens the place or shop search.
  Future<void> _search() async {
    final result = await openCustomerSearch(
      context,
      shops: widget.shops,
      initialQuery: '',
    );
    if (!mounted || result == null) return;
    final shop = result.shop;
    final place = result.place ?? (shop == null ? null : CustomerPlace(
      name: shop.name,
      address: shop.address,
      point: LatLng(shop.latitude, shop.longitude),
    ));
    if (place != null) {
      _move(place.point, place: place);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a search suggestion or tap the map.')),
      );
    }
  }

  // Returns the selected location to the previous screen.
  // Return the chosen area to the caller after the customer confirms it.
  void _confirm() {
    if (!_ready) return;
    final center = _map.camera.center;
    if (!center.latitude.isFinite || center.latitude.abs() > 85.05112878 ||
        !center.longitude.isFinite) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Move the pin back onto the map.')),
      );
      return;
    }
    final point = LatLng(center.latitude, (center.longitude + 180) % 360 - 180);
    final named = _place;
    final pin = named != null &&
        (named.point.latitude - point.latitude).abs() < 0.00001 &&
        (named.point.longitude - point.longitude).abs() < 0.00001
        ? named
        : CustomerPlace(name: 'Pinned location', address: '', point: point);
    Navigator.pop(context, CustomerLocationChoice.pinned(pin));
  }

  // Records a map tile loading error.
  void _reportTileError(int version) {
    if (!mounted || _tileError || version != _tileVersion) return;
    // Wait until the current frame finishes before loading or updating the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && version == _tileVersion && !_tileError) {
        setState(() => _tileError = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final version = _tileVersion;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Choose location', style: TextStyle(
          fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text,
        )),
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              // Reuse CustomerMapCanvas from customer_map_canvas.dart.
              CustomerMapCanvas(
                controller: _map,
                options: MapOptions(
                  initialCenter: _start,
                  initialZoom: widget.pin == null && widget.deviceLocation == null ? 11 : 15,
                  minZoom: 2,
                  maxZoom: CustomerMapConstants.maxZoom,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onMapReady: () {
                    if (mounted) setState(() => _ready = true);
                  },
                  onTap: (_, point) => _move(point),
                  onPositionChanged: (_, gesture) {
                    if (gesture && mounted && _place != null) {
                      setState(() => _place = null);
                    }
                  },
                ),
                tileKey: ValueKey(version),
                onTileError: (_) => _reportTileError(version),
              ),
              const IgnorePointer(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 44),
                    child: Icon(Icons.location_on, color: AppColors.primary, size: 48,
                        shadows: [Shadow(color: Colors.white, blurRadius: 5)]),
                  ),
                ),
              ),
              const IgnorePointer(child: Center(
                child: CircleAvatar(radius: 4, backgroundColor: AppColors.primary),
              )),
              Positioned(
                top: 12, left: 16, right: 16,
                child: Material(
                  elevation: 3,
                  color: Colors.white.withAlpha(241),
                  shadowColor: Colors.black26,
                  borderRadius: BorderRadius.circular(26),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(26),
                    onTap: _ready ? _search : null,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        const Icon(Icons.search, color: AppColors.primary, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text(_place?.name ?? 'Search a shop or area',
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ]),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0, bottom: 0,
                child: Material(
                  color: Colors.white.withAlpha(235),
                  child: InkWell(
                    onTap: () async {
                      final url = Uri.parse(CustomerMapConstants.creditsUrl);
                      if (await canLaunchUrl(url)) await launchUrl(url);
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Text(CustomerMapConstants.creditsLabel, style: TextStyle(fontSize: 11)),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.42),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
              child: Column(children: [
                if (_tileError)
                  TextButton(
                    onPressed: () => setState(() {
                      _tileError = false;
                      _tileVersion++;
                    }),
                    child: const Text('Some map tiles failed to load. Retry'),
                  ),
                const Text('Tap a spot or drag the map under the pin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.secondary, fontSize: 13)),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  onPressed: _ready ? _confirm : null,
                  child: const Text('Use this location'),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.pop(context, const CustomerLocationChoice.gps()),
                  icon: const Icon(Icons.my_location_rounded, size: 18),
                  label: const Text('Use my current location'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}