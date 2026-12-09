import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_colors.dart';
import '../constants/service_catalog.dart';
import '../widgets/map_shop_preview.dart';
import '../widgets/shop_model.dart';

class CustomerMapScreen extends StatefulWidget {
  const CustomerMapScreen({
    super.key,
    required this.shops,
    required this.onBack,
    required this.onBook,
    this.onDirections,
    this.isDemo = true,
  });

  final List<ShopModel> shops;
  final VoidCallback onBack;
  final ValueChanged<ShopModel> onBook;
  final ValueChanged<ShopModel>? onDirections;
  final bool isDemo;

  @override
  State<CustomerMapScreen> createState() => _CustomerMapScreenState();
}

class _CustomerMapScreenState extends State<CustomerMapScreen> {
  // Kathmandu is the starting area when no shops are available.
  static const kathmandu = LatLng(27.7172, 85.3240);
  final mapController = MapController();
  final reloadTiles = StreamController<void>.broadcast();

  // Keep the selection and search state on this page.
  String? selectedId;
  String query = '';
  bool showList = false;
  bool mapReady = false;
  bool tileError = false;
  Set<String>? areaShopIds;

  // A missing location is saved as 0,0 by the existing shop model.
  bool hasLocation(ShopModel shop) {
    return shop.latitude.isFinite &&
        shop.longitude.isFinite &&
        shop.latitude.abs() <= 85.05112878 &&
        shop.longitude.abs() <= 180 &&
        (shop.latitude != 0 || shop.longitude != 0);
  }

  LatLng position(ShopModel shop) => LatLng(shop.latitude, shop.longitude);

  // Use the shops passed from Discover, not another list of sample data.
  List<ShopModel> get matchingShops {
    final text = query.trim().toLowerCase();
    final shops = <ShopModel>[];
    for (final shop in widget.shops) {
      if (hasLocation(shop) &&
          (shop.name.toLowerCase().contains(text) ||
              shop.address.toLowerCase().contains(text))) {
        shops.add(shop);
      }
    }
    return shops;
  }

  // Search this area narrows down the existing shop results.
  List<ShopModel> get results {
    final shops = <ShopModel>[];
    for (final shop in matchingShops) {
      if (areaShopIds == null || areaShopIds!.contains(shop.placeId)) {
        shops.add(shop);
      }
    }
    return shops;
  }

  ShopModel? get selectedShop {
    final shops = results;
    for (final shop in shops) {
      if (shop.placeId == selectedId) return shop;
    }
    return shops.isEmpty ? null : shops.first;
  }

  // Fit all the shops in the map instead of zooming in on the first one.
  CameraFit? fitShops(List<ShopModel> shops, double height) {
    if (shops.length < 2 || height < 150) return null;
    return CameraFit.coordinates(
      coordinates: [for (final shop in shops) position(shop)],
      padding: EdgeInsets.fromLTRB(32, height >= 280 ? 116 : 20, 32, 32),
      maxZoom: 15,
    );
  }

  // Return to the shop area without asking for the user's GPS location.
  void centerMap() {
    if (!mapReady) return;
    final shops = results;
    final fit = fitShops(shops, mapController.camera.nonRotatedSize.height);
    if (fit != null) {
      mapController.fitCamera(fit);
    } else {
      mapController.move(shops.isEmpty ? kathmandu : position(shops.first), 14);
    }
  }

  // Real shops may arrive after the map has already opened.
  @override
  void didUpdateWidget(covariant CustomerMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDemo != widget.isDemo ||
        (!oldWidget.shops.any(hasLocation) && widget.shops.any(hasLocation))) {
      selectedId = null;
      areaShopIds = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) centerMap();
      });
    }
  }

  // Close the map and the retry stream when leaving this page.
  @override
  void dispose() {
    reloadTiles.close();
    mapController.dispose();
    super.dispose();
  }

  // Report download errors instead of leaving a blank map without explanation.
  void onTileError(Object error) {
    if (!mounted || tileError) return;
    debugPrint('KapalTime map tile error: $error');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !tileError) setState(() => tileError = true);
    });
  }

  void retryMap() {
    setState(() => tileError = false);
    reloadTiles.add(null);
  }

  // Draw lightweight Flutter markers at the actual shop coordinates.
  List<Marker> get markers {
    final items = <Marker>[];
    final selected = selectedShop;
    for (final shop in results) {
      final active = shop.placeId == selected?.placeId;
      final price = shop.startingPrice;
      final label = price == null
          ? 'Shop'
          : widget.isDemo
          ? '£$price'
          : formatRupees(price);
      items.add(
        Marker(
          point: position(shop),
          width: 110,
          height: 48,
          child: Center(
            child: GestureDetector(
              onTap: () => setState(() => selectedId = shop.placeId),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : AppColors.text,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0x26000000), blurRadius: 6),
                  ],
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return items;
  }

  // Find shops inside the part of the map the customer is viewing.
  void searchArea() {
    if (!mapReady) return;
    final bounds = mapController.camera.visibleBounds;
    final ids = <String>{};
    for (final shop in matchingShops) {
      if (bounds.contains(position(shop))) ids.add(shop.placeId);
    }
    setState(() {
      areaShopIds = ids;
      selectedId = null;
    });
  }

  void resetSearch() {
    setState(() {
      query = '';
      areaShopIds = null;
      selectedId = null;
    });
  }

  // Keep the existing shop name and address search working.
  Future<void> searchShops() async {
    String text = query;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Search nearby shops'),
        content: TextFormField(
          initialValue: query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (value) => text = value,
          onFieldSubmitted: (value) => Navigator.pop(dialogContext, value),
          decoration: const InputDecoration(hintText: 'Shop or area'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, ''),
            child: const Text('Clear'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, text),
            child: const Text('Search'),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      query = result.trim();
      areaShopIds = null;
      selectedId = null;
    });
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // Open links outside KapalTime, including the map credits.
  Future<void> openLink(Uri url, String error) async {
    try {
      final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!opened && mounted) showMessage(error);
    } catch (_) {
      if (mounted) showMessage(error);
    }
  }

  // Directions still use the existing callback or the Google Maps link.
  Future<void> directions(ShopModel shop) async {
    if (widget.onDirections != null) {
      widget.onDirections!(shop);
      return;
    }
    if (widget.isDemo) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Sample shop location'),
          content: Text(
            '${shop.address}\n\nThis is sample data, not a verified barber shop.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Open Maps'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    await openLink(
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': '${shop.latitude},${shop.longitude}',
      }),
      'Could not open Google Maps.',
    );
  }

  // Reuse the same floating pill for the search and view controls.
  Widget mapButton(String label, IconData icon, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 1,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }

  // One search bar replaces the separate bulky header and search button.
  Widget searchBar() {
    return Material(
      color: AppColors.surface,
      elevation: 3,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back to Discover',
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          ),
          Expanded(
            child: InkWell(
              onTap: searchShops,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  query.isEmpty ? 'Search nearby shops' : query,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Search shops',
            onPressed: searchShops,
            icon: const Icon(Icons.search_rounded, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  // The two small actions stay together, even on narrower phones.
  Widget mapActions() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        mapButton('Search this area', Icons.search_rounded, searchArea),
        mapButton(
          'List',
          Icons.format_list_bulleted_rounded,
          () => setState(() => showList = true),
        ),
      ],
    );
  }

  // Reuse the existing card and its booking/directions actions.
  Widget preview(ShopModel shop) {
    return MapShopPreview(
      shop: shop,
      onBook: () => widget.onBook(shop),
      onDirections: () => directions(shop),
    );
  }

  Widget emptyMessage() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'No shops found',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const Text(
            'Try another area or clear the search.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.secondary, fontSize: 12),
          ),
          TextButton(onPressed: resetSearch, child: const Text('Clear search')),
        ],
      ),
    );
  }

  // Display the actual map tiles with a small set of floating controls.
  Widget mapCanvas() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final shops = results;
        final compact = constraints.maxHeight < 280;
        final map = Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: mapController,
                options: MapOptions(
                  initialCenter: shops.isEmpty
                      ? kathmandu
                      : position(shops.first),
                  initialZoom: 14,
                  initialCameraFit: fitShops(shops, constraints.maxHeight),
                  minZoom: 3,
                  maxZoom: 19,
                  backgroundColor: AppColors.muted,
                  backgroundGridOptions: null,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onMapReady: () => mapReady = true,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName:
                        'com.example.haircut_appointment_booking_system',
                    maxNativeZoom: 19,
                    reset: reloadTiles.stream,
                    evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                    errorTileCallback: (_, error, stackTrace) =>
                        onTileError(error),
                  ),
                  MarkerLayer(markers: markers),
                ],
              ),
            ),
            if (!compact)
              Positioned(
                top: 12,
                left: 14,
                right: 14,
                child: Column(
                  children: [
                    searchBar(),
                    const SizedBox(height: 8),
                    mapActions(),
                  ],
                ),
              ),
            // Pinch to zoom; this button simply brings the shops back into view.
            Positioned(
              right: 14,
              bottom: 36,
              child: Material(
                color: AppColors.surface,
                shape: const CircleBorder(),
                elevation: 2,
                child: IconButton(
                  tooltip: 'Show all matching shops',
                  onPressed: centerMap,
                  icon: const Icon(
                    Icons.center_focus_strong,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            if (tileError)
              Positioned(
                left: 12,
                right: 74,
                bottom: 36,
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Map tiles could not load',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                        TextButton(
                          onPressed: retryMap,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            // Keep the credits visible and clearly label demo data.
            Positioned(
              left: 6,
              right: 6,
              bottom: 4,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  if (widget.isDemo)
                    const ColoredBox(
                      color: AppColors.surface,
                      child: Padding(
                        padding: EdgeInsets.all(3),
                        child: Text(
                          'Sample shops',
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    ),
                  Material(
                    color: AppColors.surface,
                    child: InkWell(
                      onTap: () => openLink(
                        Uri.parse('https://www.openstreetmap.org/copyright'),
                        'Could not open map credits.',
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(3),
                        child: Text(
                          '© OpenStreetMap contributors',
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
        // On a short screen, put the controls above the map to leave room for pins.
        return Column(
          children: [
            compact
                ? Column(children: [searchBar(), mapActions()])
                : const SizedBox.shrink(),
            Expanded(child: map),
          ],
        );
      },
    );
  }

  // Keep the preview separate from the map so it never covers the attribution.
  Widget mapView() {
    final shop = selectedShop;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 640;
        final card = Padding(
          padding: const EdgeInsets.all(12),
          child: shop == null ? emptyMessage() : preview(shop),
        );
        return Flex(
          direction: wide ? Axis.horizontal : Axis.vertical,
          children: [
            Expanded(child: mapCanvas()),
            if (wide)
              SizedBox(width: 290, child: SingleChildScrollView(child: card))
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * 0.40,
                ),
                child: SingleChildScrollView(child: card),
              ),
          ],
        );
      },
    );
  }

  // The existing list view shares the same filtered shops and preview widget.
  Widget listView() {
    final shops = results;
    return Column(
      children: [
        Padding(padding: const EdgeInsets.all(12), child: searchBar()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${shops.length} shops',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              mapButton(
                'Map',
                Icons.map_outlined,
                () => setState(() => showList = false),
              ),
            ],
          ),
        ),
        if (query.isNotEmpty || areaShopIds != null)
          TextButton(onPressed: resetSearch, child: const Text('Clear search')),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              if (shops.isEmpty) emptyMessage(),
              for (final shop in shops)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: preview(shop),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Discover already supplies the logo and floating navigation bar.
    // Leave room for that bar and keep the map alive while viewing the list.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: IndexedStack(
        index: showList ? 1 : 0,
        sizing: StackFit.expand,
        children: [mapView(), listView()],
      ),
    );
  }
}
