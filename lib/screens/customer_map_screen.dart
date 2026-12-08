import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../widgets/customer_map_canvas.dart';
import '../widgets/map_shop_preview.dart';
import '../widgets/shop_model.dart';

class CustomerMapScreen extends StatefulWidget {
  const CustomerMapScreen({
    super.key,
    required this.shops,
    required this.onBack,
    required this.onBook,
    this.onDirections,
  });

  final List<ShopModel> shops;
  final VoidCallback onBack;
  final ValueChanged<ShopModel> onBook;
  final ValueChanged<ShopModel>? onDirections;

  @override
  State<CustomerMapScreen> createState() => _CustomerMapScreenState();
}

class _CustomerMapScreenState extends State<CustomerMapScreen> {
  String? selectedId;
  String query = '';
  bool showList = false;
  Offset pan = Offset.zero;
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

  // Fit the supplied coordinates into a temporary map layout.
  // This is only a schematic, not a geographic map projection.
  Offset markerPosition(ShopModel shop, Size size) {
    double minLat = shop.latitude;
    double maxLat = shop.latitude;
    double minLng = shop.longitude;
    double maxLng = shop.longitude;

    for (final item in widget.shops) {
      if (item.latitude < minLat) minLat = item.latitude;
      if (item.latitude > maxLat) maxLat = item.latitude;
      if (item.longitude < minLng) minLng = item.longitude;
      if (item.longitude > maxLng) maxLng = item.longitude;
    }

    final x = maxLng == minLng ? 0.5 :
    (shop.longitude - minLng) / (maxLng - minLng);
    final y = maxLat == minLat ? 0.5 :
    (maxLat - shop.latitude) / (maxLat - minLat);

    // Leave room for the header and search controls.
    final top = mapTop(size);
    final usableHeight = (size.height - top).clamp(0.0, size.height).toDouble();
    return Offset(
      size.width * (0.18 + x * 0.64 + pan.dx),
      top + usableHeight * (0.18 + y * 0.64) + pan.dy * size.height,
    );
  }

  double mapTop(Size size) {
    return size.height > 200 ? 135.0 : size.height * 0.60;
  }

  bool isInMapArea(ShopModel shop, Size size) {
    final point = markerPosition(shop, size);
    return point.dx >= 0 && point.dx <= size.width &&
        point.dy >= mapTop(size) && point.dy <= size.height;
  }

  void moveMap(DragUpdateDetails details, Size size) {
    if (size.width == 0 || size.height == 0) return;
    setState(() {
      pan = Offset(
        (pan.dx + details.delta.dx / size.width).clamp(-0.65, 0.65).toDouble(),
        (pan.dy + details.delta.dy / size.height).clamp(-0.65, 0.65).toDouble(),
      );
    });
  }

  // For now, search the demo shops inside the visible map area.
  void searchArea(Size size) {
    final ids = <String>{};
    for (final shop in matchingShops) {
      if (isInMapArea(shop, size)) ids.add(shop.placeId);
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
      pan = Offset.zero;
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
      pan = Offset.zero;
    });
  }

  void directions(ShopModel shop) {
    if (widget.onDirections != null) {
      widget.onDirections!(shop);
      return;
    }
    // Replace this preview with live directions later.
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.near_me_outlined, color: AppColors.primary, size: 28),
              const SizedBox(height: 12),
              const Text('Directions', style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.text,
              )),
              const SizedBox(height: 12),
              Text(shop.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(shop.address, style: const TextStyle(color: AppColors.secondary)),
              const SizedBox(height: 16),
              const Text(
                'Live routes will be available when shop locations are connected.',
                style: TextStyle(color: AppColors.secondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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

  Widget mapButton(String label, IconData icon, VoidCallback onTap) {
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
      color: const Color(0xFFE9EDE3),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = constraints.biggest;
                return GestureDetector(
                  onPanUpdate: (details) => moveMap(details, size),
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned.fill(child: CustomerMapBackground(pan: pan)),
                      for (final item in results)
                        if (isInMapArea(item, size))
                          Positioned(
                            left: markerPosition(item, size).dx - 43,
                            top: markerPosition(item, size).dy - 24,
                            width: 86,
                            height: 48,
                            child: Center(
                              child: MapShopMarker(
                                shop: item,
                                selected: item.placeId == shop?.placeId,
                                onTap: () => setState(() => selectedId = item.placeId),
                              ),
                            ),
                          ),
                      Positioned(top: 12, left: 14, right: 14, child: header()),
                      Positioned(
                        top: 82,
                        left: 8,
                        right: 8,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            mapButton('Search this area', Icons.search, () => searchArea(size)),
                            const SizedBox(width: 8),
                            mapButton('List', Icons.format_list_bulleted, () {
                              setState(() => showList = true);
                            }),
                          ],
                        ),
                      ),
                      Positioned(
                        bottom: 5, left: 12, right: 12,
                        child: IgnorePointer(
                          child: Text(
                            areaShopIds == null && query.isEmpty
                                ? 'Map preview · Sample shops'
                                : '${results.length} shops found · Map preview',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 10, color: AppColors.secondary),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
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
    return showList ? listView(bottomPadding) : mapView(bottomPadding);
  }
}
