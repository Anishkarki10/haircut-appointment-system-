import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_colors.dart';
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
  String? selectedId;
  String query = '';
  bool showList = false;
  final mapController = MapController();
  final tileProvider = NetworkTileProvider(headers: {
    'User-Agent': 'KapalTime/1.0 (+https://github.com/Anishkarki10/haircut-appointment-system-)',
  });
  bool mapReady = false;
  Set<String>? areaShopIds;

  List<ShopModel> get matchingShops {
    final results = <ShopModel>[];
    final text = query.trim().toLowerCase();
    for (final shop in widget.shops) {
      if (shop.name.toLowerCase().contains(text) ||
          shop.address.toLowerCase().contains(text)) {
        results.add(shop);
      }
    }
    return results;
  }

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

  // Use the same coordinates as the Discover shops.
  LatLng position(ShopModel shop) {
    return LatLng(shop.latitude, shop.longitude);
  }

  LatLng get initialCenter {
    return widget.shops.isEmpty
        ? const LatLng(27.7172, 85.3240)
        : position(widget.shops.first);
  }

  @override
  void dispose() {
    mapController.dispose();
    super.dispose();
  }

  // Reuse the shop coordinates and show the price on each marker.
  List<Marker> get markers {
    final items = <Marker>[];
    final selected = selectedShop;

    for (final shop in results) {
      final isSelected = shop.placeId == selected?.placeId;
      items.add(Marker(
        point: position(shop),
        width: 86,
        height: 44,
        alignment: Alignment.topCenter,
        child: Center(
          child: GestureDetector(
            onTap: () => setState(() => selectedId = shop.placeId),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.text,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                  bottomLeft: Radius.circular(4),
                ),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(color: Color(0x33000000), blurRadius: 6),
                ],
              ),
              child: Text(
                shop.startingPrice == null ? 'Shop' : '£${shop.startingPrice}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ));
    }
    return items;
  }

  // Search the supplied shops inside the current map boundaries.
  void searchArea() {
    if (!mapReady) return;

    final bounds = mapController.camera.visibleBounds;
    final ids = <String>{};
    for (final shop in matchingShops) {
      if (bounds.contains(position(shop))) {
        ids.add(shop.placeId);
      }
    }
    setState(() {
      areaShopIds = ids;
      selectedId = null;
    });
  }

  Future<void> openAttribution() async {
    try {
      final opened = await launchUrl(
        Uri.parse('https://www.openstreetmap.org/copyright'),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) showMessage('Could not open map credits.');
    } catch (_) {
      if (mounted) showMessage('Could not open map credits.');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void resetSearch() {
    setState(() {
      query = '';
      areaShopIds = null;
      selectedId = null;
    });
  }

  Future<void> searchShops() async {
    String text = query;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Search nearby shops'),
        content: TextFormField(
          initialValue: query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (value) => text = value,
          onFieldSubmitted: (value) => Navigator.pop(dialogContext, value),
          decoration: InputDecoration(
            hintText: 'Shop or area',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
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
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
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

  // Open Google Maps instead of building a routing service.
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

    final url = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${shop.latitude},${shop.longitude}',
    });

    try {
      final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!opened && mounted) showMessage('Could not open Google Maps.');
    } catch (_) {
      if (mounted) showMessage('Could not open Google Maps.');
    }
  }

  Widget headerButton(IconData icon, String label, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
        color: AppColors.surface,
      ),
      child: IconButton(
        tooltip: label,
        onPressed: onTap,
        icon: Icon(icon, color: AppColors.text, size: 22),
      ),
    );
  }

  Widget header() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(32),
        boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 18)],
      ),
      child: Row(
        children: [
          headerButton(Icons.arrow_back, 'Back to Discover', widget.onBack),
          const Expanded(
            child: Text('Nearby', textAlign: TextAlign.center, style: TextStyle(
              color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w700,
            )),
          ),
          headerButton(Icons.search, 'Search shops', searchShops),
        ],
      ),
    );
  }

  Widget mapButton(String label, IconData icon, VoidCallback? onTap) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 19),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.text,
        backgroundColor: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }

  Widget preview(ShopModel shop) {
    return MapShopPreview(
      shop: shop,
      onBook: () => widget.onBook(shop),
      onDirections: () => directions(shop),
    );
  }

  Widget emptyMessage() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('No shops found', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text('Try another area or clear the search.', textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondary, fontSize: 12)),
          TextButton(onPressed: resetSearch, child: const Text('Clear search')),
        ],
      ),
    );
  }

  Widget mapView(double bottomPadding) {
    final shop = selectedShop;
    return ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: FlutterMap(
                    mapController: mapController,
                    options: MapOptions(
                      initialCenter: initialCenter,
                      initialZoom: 13,
                      maxZoom: 19,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onMapReady: () => mapReady = true,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        tileProvider: tileProvider,
                        maxNativeZoom: 19,
                      ),
                      MarkerLayer(markers: markers),
                    ],
                  ),
                ),
                // Keep OpenStreetMap credits visible on the map.
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.94),
                    child: InkWell(
                      onTap: openAttribution,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                        child: Text(
                          '© OpenStreetMap contributors',
                          style: TextStyle(fontSize: 10, color: AppColors.text),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12, left: 14, right: 14,
                  child: header(),
                ),
                Positioned(
                  top: 78, left: 8, right: 8,
                  child: Column(
                    children: [
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          mapButton(
                            'Search this area',
                            Icons.search,
                            searchArea,
                          ),
                          mapButton('List', Icons.format_list_bulleted, () {
                            setState(() => showList = true);
                          }),
                        ],
                      ),
                      if (widget.isDemo)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('Sample shops', style: TextStyle(
                            fontSize: 11, color: AppColors.secondary,
                          )),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(12, 6, 12, bottomPadding + 10),
            child: shop == null ? emptyMessage() : preview(shop),
          ),
        ],
      ),
    );
  }

  Widget listView(double bottomPadding) {
    final shops = results;
    return Column(
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 0), child: header()),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(child: Text('${shops.length} nearby ${shops.length == 1 ? 'shop' : 'shops'}',
                  style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600))),
              TextButton.icon(
                onPressed: () => setState(() => showList = false),
                icon: const Icon(Icons.map_outlined, size: 19),
                label: const Text('Map view'),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              ),
            ],
          ),
        ),
        if (query.isNotEmpty || areaShopIds != null)
          TextButton(onPressed: resetSearch, child: const Text('Clear search')),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(12, 8, 12, bottomPadding + 12),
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
    // The parent already provides the shared header and floating bottom bar.
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    // Keep the map alive when switching to the list.
    return IndexedStack(
      index: showList ? 1 : 0,
      sizing: StackFit.expand,
      children: [mapView(bottomPadding), listView(bottomPadding)],
    );
  }
}
