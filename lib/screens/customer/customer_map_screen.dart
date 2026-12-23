import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/service_catalog.dart';
import '../../utils/customer/customer_location.dart';
import '../../utils/customer/customer_place_search.dart';
import '../../widgets/customer/customer_map_shop_preview.dart';
import '../../widgets/customer/customer_map_search_sheet.dart';
import '../../widgets/customer/customer_map_directions_sheet.dart';
import '../../model/shared/shop_model.dart';

class CustomerMapScreen extends StatefulWidget {
  const CustomerMapScreen({
    super.key,
    required this.shops,
    this.allShops,
    this.initialSearch,
    required this.onBack,
    required this.onBook,
    this.onDirections,
    this.isDemo = false,
    this.currentLocation,
    this.locating = false,
    this.locationMessage,
    this.onLocate,
    this.onLocationSettings,
    this.shopsLoading = false,
    this.shopsError = false,
    this.onRefreshShops,
  });

  final List<ShopModel> shops;
  final List<ShopModel>? allShops;
  final MapSearchResult? initialSearch;
  final VoidCallback onBack;
  final ValueChanged<ShopModel> onBook;
  final ValueChanged<ShopModel>? onDirections;
  final bool isDemo;
  final LatLng? currentLocation;
  final bool locating;
  final String? locationMessage;
  final Future<LatLng?> Function()? onLocate;
  final VoidCallback? onLocationSettings;
  final bool shopsLoading;
  final bool shopsError;
  final VoidCallback? onRefreshShops;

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
  CustomerPlace? selectedPlace;
  String? searchShopName;

  String get searchLabel => selectedPlace?.name ?? searchShopName ?? query;
  bool get searching => searchLabel.isNotEmpty;
  bool showList = false;
  bool mapReady = false;
  bool movedByCustomer = false;
  int cameraAction = 0;

  void keepCamera() {
    movedByCustomer = true;
    cameraAction++;
  }
  bool tileError = false;
  LatLngBounds? visibleArea;
  Timer? areaTimer;

  @override
  void initState() {
    super.initState();
    final result = widget.initialSearch;
    if (result != null) {
      selectedPlace = result.place;
      selectedId = result.shop?.placeId;
      searchShopName = result.shop?.name;
      query = result.place == null && result.shop == null ? result.query : '';
    }
  }

  // Use the same coordinate validation as Discover.
  bool hasLocation(ShopModel shop) => hasShopLocation(shop);

  LatLng position(ShopModel shop) => LatLng(shop.latitude, shop.longitude);

  // Discover already applied service, price, favourite and rating filters.
  List<ShopModel> get searchableShops => widget.shops.where(hasLocation).toList();
  List<ShopModel> get locatedShops => searchableShops;

  List<ShopModel> get matchingShops {
    return locatedShops.where((shop) => matchesCustomerSearch(shop, query)).toList();
  }

  // The list shows the shops in the current map area. Keep all matching
  // markers on the map so new ones can appear as the customer moves around.
  List<ShopModel> get visibleShops {
    final bounds = visibleArea;
    final shops = matchingShops.where((shop) {
      return bounds == null || bounds.contains(position(shop));
    }).toList();
    final location = widget.currentLocation;
    if (location != null) {
      shops.sort((a, b) => shopDistanceKm(location, a)!
          .compareTo(shopDistanceKm(location, b)!));
    }
    return shops;
  }

  // Wait until the map settles before refreshing the nearby shop count.
  void updateArea() {
    areaTimer?.cancel();
    areaTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || !mapReady) return;
      final camera = mapController.camera;
      if (camera.nonRotatedSize.width <= 0 ||
          camera.nonRotatedSize.height <= 0) {
        return;
      }
      setState(() => visibleArea = camera.visibleBounds);
    });
  }

  // Only show a preview after the customer chooses a visible marker.
  ShopModel? get selectedShop {
    for (final shop in matchingShops) {
      if (shop.placeId == selectedId) return shop;
    }
    return null;
  }

  // Keep the chosen shop highlighted until the preview is closed.
  void selectShop(ShopModel shop, {double? zoom}) {
    keepCamera();
    final action = cameraAction;
    setState(() {
      selectedId = shop.placeId;
      if (searchShopName != null) searchShopName = shop.name;
      showList = false;
    });
    // The card takes up some map space, so keep the chosen pin in view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && mapReady && action == cameraAction && selectedId == shop.placeId) {
        mapController.move(position(shop), zoom ?? mapController.camera.zoom);
        updateArea();
      }
    });
  }

  void closePreview() {
    setState(() => selectedId = null);
  }

  // Fit all the shops in the map instead of zooming in on the first one.
  CameraFit? fitShops(List<ShopModel> shops, double height) {
    if (shops.length < 2 || height < 150) return null;
    return CameraFit.coordinates(
      coordinates: [for (final shop in shops) position(shop)],
      padding: EdgeInsets.fromLTRB(
        32,
        height >= 280 + MediaQuery.paddingOf(context).top
            ? 116 + MediaQuery.paddingOf(context).top
            : 20,
        32,
        32,
      ),
      maxZoom: 15,
    );
  }

  // With no search, return to the customer instead of an unrelated shop.
  void centerMap() {
    if (!mapReady) return;
    final place = selectedPlace;
    if (place != null) {
      mapController.move(place.point, 15);
      updateArea();
      return;
    }
    final location = widget.currentLocation;
    if (query.isEmpty && location != null) {
      mapController.move(location, 14);
      updateArea();
      return;
    }
    final shops = matchingShops;
    if (shops.isEmpty && query.isNotEmpty) return;
    final fit = fitShops(shops, mapController.camera.nonRotatedSize.height);
    if (fit != null) {
      mapController.fitCamera(fit);
    } else {
      mapController.move(shops.isEmpty ? kathmandu : position(shops.first), 14);
    }
    updateArea();
  }

  // A location fix may arrive after the map has already opened.
  @override
  void didUpdateWidget(covariant CustomerMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (movedByCustomer || selectedId != null) return;
    if (query.isNotEmpty && oldWidget.shops.isEmpty && widget.shops.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !movedByCustomer && query.isNotEmpty && !showList) centerMap();
      });
    }
    if (oldWidget.currentLocation == null && widget.currentLocation != null && !searching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !movedByCustomer && !showList && !searching) centerMap();
      });
    } else if (widget.currentLocation == null &&
        !oldWidget.shops.any(hasLocation) && widget.shops.any(hasLocation)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !movedByCustomer && !showList && !searching) centerMap();
      });
    }
  }

  // Refresh the device location when the customer taps the location button.
  Future<void> locateMe() async {
    if (widget.locating) return;
    final action = ++cameraAction;
    final locate = widget.onLocate;
    final LatLng? location;
    try {
      location = locate == null ? widget.currentLocation : await locate();
    } catch (_) {
      if (mounted && action == cameraAction) {
        showMessage('Could not get your location. Check GPS and try again.');
      }
      return;
    }
    if (!mounted || action != cameraAction) return;
    if (location == null) {
      showMessage('Location unavailable. Check permission and GPS, then try again.');
      return;
    }
    if (mapReady) {
      movedByCustomer = false;
      setState(() {
        selectedId = null;
        selectedPlace = null;
        searchShopName = null;
        query = '';
        showList = false;
      });
      mapController.move(location, 14);
      updateArea();
    }
  }

  // Close the map and the retry stream when leaving this page.
  @override
  void dispose() {
    areaTimer?.cancel();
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
    final location = widget.currentLocation;
    // The blue dot is the device position, not a barber shop.
    if (location != null) {
      items.add(Marker(point: location, width: 34, height: 34,
        child: Center(child: Container(
          width: 20, height: 20,
          decoration: BoxDecoration(
            color: const Color(0xFF4285F4),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(color: Color(0x554285F4), blurRadius: 8, spreadRadius: 4)],
          ),
        )),
      ));
    }
    // A searched place is a green navigation marker, not a bookable shop.
    final place = selectedPlace;
    if (place != null) {
      items.add(Marker(point: place.point, width: 36, height: 36,
        alignment: Alignment.topCenter,
        child: const Icon(Icons.location_on_rounded,
            color: AppColors.primary, size: 36),
      ));
    }
    final selected = selectedShop;
    // Draw the selected marker last so its highlight stays visible.
    final shops = [
      for (final shop in matchingShops)
        if (shop.placeId != selected?.placeId) shop,
      ?selected,
    ];
    for (final shop in shops) {
      final active = shop.placeId == selected?.placeId;
      // Show the cheapest offered service at the salon's own prices.
      final price = widget.isDemo
          ? shop.startingPrice
          : startingPriceFor(shop.services, shop.prices, shop.ownServices);
      final label = price == null
          ? 'Price not listed'
          : widget.isDemo
          ? 'From £$price'
          : 'From ${formatRupees(price)}';
      items.add(Marker(
        point: position(shop),
        width: 118,
        height: 68,
        // Keep the pin above its real location, with the tip at the shop.
        alignment: Alignment.topCenter,
        child: GestureDetector(
          onTap: () => selectShop(shop),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    constraints: const BoxConstraints(maxWidth: 118),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: active ? const Color(0xFFB3261E) : const Color(0xFFE0E0E0),
                      ),
                      boxShadow: const [
                        BoxShadow(color: Color(0x20000000), blurRadius: 3),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          shop.name.trim().isEmpty ? 'Barber shop' : shop.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                            height: 1.15,
                          ),
                        ),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF555555),
                            fontWeight: FontWeight.w500,
                            fontSize: 10,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // A slightly darker red shows which shop is selected.
                  Icon(
                    Icons.location_on,
                    size: 28,
                    color: active ? const Color(0xFFB3261E) : const Color(0xFFEA4335),
                    shadows: const [
                      Shadow(color: Colors.white, blurRadius: 2),
                      Shadow(color: Color(0x33000000), blurRadius: 3),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ));
    }
    return items;
  }

  // Clear the search and return to the customer's current area.
  void resetSearch() {
    final action = ++cameraAction;
    movedByCustomer = false;
    setState(() {
      query = '';
      selectedId = null;
      selectedPlace = null;
      searchShopName = null;
      showList = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && action == cameraAction && !showList) centerMap();
    });
  }

  // Use the same live search sheet as Discover.
  Future<void> searchShops() async {
    cameraAction++; // Ignore an earlier location request while searching.
    final result = await openCustomerSearch(context,
        shops: searchableShops, initialQuery: searchLabel, isDemo: widget.isDemo);
    if (!mounted || result == null) return;
    final action = ++cameraAction;
    movedByCustomer = false;
    final shop = result.shop;
    setState(() {
      selectedPlace = result.place;
      searchShopName = shop?.name;
      query = shop == null && result.place == null ? result.query.trim() : '';
      selectedId = null;
      showList = false;
      visibleArea = null;
    });
    if (shop != null) {
      selectShop(shop, zoom: 16);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && action == cameraAction && !showList) centerMap();
      });
    }
  }

  // Capture the current area before opening the list, even if the map
  // is still waiting for the automatic area update.
  void toggleView() {
    if (!showList && mapReady) {
      final camera = mapController.camera;
      if (camera.nonRotatedSize.width > 0 &&
          camera.nonRotatedSize.height > 0) {
        visibleArea = camera.visibleBounds;
      }
    }
    setState(() => showList = !showList);
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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

  // Let Google Maps calculate the route using the saved shop location.
  Future<void> directions(ShopModel shop) async {
    if (!hasLocation(shop)) {
      showMessage('This shop has not added its location yet.');
      return;
    }

    // Keep the optional callback for future integration with another screen.
    if (widget.onDirections != null) {
      widget.onDirections!(shop);
      return;
    }

    // Choose a travel mode in a rounded sheet instead of an alert dialog.
    final mode = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x22000000),
      builder: (_) => CustomerMapDirectionsSheet(
        shop: shop,
        isDemo: widget.isDemo,
        distanceLabel: shopDistanceLabel(widget.currentLocation, shop),
        hasOrigin: widget.currentLocation != null,
      ),
    );
    if (!mounted || mode == null) return;

    // Pass the latest shared location when permission has been granted.
    // Otherwise Maps can ask the customer for a starting point.
    final origin = widget.currentLocation;
    final url = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      if (origin != null) 'origin': '${origin.latitude},${origin.longitude}',
      'destination': '${shop.latitude},${shop.longitude}',
      'travelmode': mode,
    });
    // Try the external app first, then a browser-capable platform handler.
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The emulator may not have Google Maps installed.
    }
    if (!mounted) return;
    try {
      if (await launchUrl(url, mode: LaunchMode.platformDefault)) return;
    } catch (_) {
      // Show an error instead of silently doing nothing.
    }
    if (mounted) showMessage('Could not open Maps. Install Google Maps or a browser.');
  }

  // The view switch lives inside the search bar to keep the map clear.
  Widget searchBar() {
    return Material(
      color: AppColors.surface,
      elevation: 2,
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
                  searchLabel.isEmpty ? 'Search shops or areas' : searchLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.text, fontSize: 14),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: !searching ? 'Search shops' : 'Clear search',
            onPressed: !searching ? searchShops : resetSearch,
            icon: Icon(!searching ? Icons.search_rounded : Icons.close_rounded,
                color: AppColors.primary),
          ),
          Container(width: 1, height: 24, color: AppColors.border),
          IconButton(
            tooltip: showList ? 'Switch to map view' : 'Switch to list view',
            onPressed: toggleView,
            icon: Icon(showList ? Icons.map_outlined : Icons.format_list_bulleted_rounded,
                color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  // A quiet status label replaces the old Search this area button.
  Widget areaLabel() {
    final count = visibleShops.length;
    String label = '$count ${count == 1 ? 'shop' : 'shops'} in this area';
    if (widget.shopsLoading) {
      label = 'Loading shops…';
    } else if (widget.shopsError) {
      return ActionChip(label: const Text('Could not load shops · Retry'),
          onPressed: widget.onRefreshShops);
    } else if (visibleArea == null) {
      label = 'Finding shops in view…';
    } else if (matchingShops.isEmpty && query.isNotEmpty) {
      label = 'No matching shops';
    } else if (count == 0) {
      label = 'No shops in this area';
    }
    // Explain when GPS is unavailable without blocking map browsing.
    if (widget.currentLocation == null && !widget.locating &&
        widget.locationMessage != null && widget.onLocationSettings != null) {
      return Wrap(alignment: WrapAlignment.center, children: [
        Chip(label: Text(label, style: const TextStyle(fontSize: 12))),
        ActionChip(label: const Text('Location settings'),
            onPressed: widget.onLocationSettings),
      ]);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label, style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
    );
  }

  // Reuse the existing card and its booking/directions actions.
  Widget preview(ShopModel shop, {bool canClose = false}) {
    return MapShopPreview(
      shop: shop,
      isDemo: widget.isDemo,
      distanceLabel: shopDistanceLabel(widget.currentLocation, shop),
      onBook: () => widget.onBook(shop),
      onDirections: () => directions(shop),
      onClose: canClose ? closePreview : null,
      // Only list cards need a shortcut back to their marker.
      onViewMap: canClose ? null : () => selectShop(shop, zoom: 15),
    );
  }

  Widget emptyMessage() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.shopsLoading ? 'Loading shops…' : widget.shopsError
              ? 'Could not load shops' : 'No shops found',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          if (!widget.shopsLoading && !widget.shopsError)
            const Text('Move the map to another area or clear the search.',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.secondary, fontSize: 12)),
          if (!widget.shopsLoading && widget.onRefreshShops != null)
            TextButton(onPressed: widget.onRefreshShops, child: const Text('Refresh shops')),
          if (searching)
            TextButton(onPressed: resetSearch, child: const Text('Clear search')),
        ],
      ),
    );
  }

  // Display the actual map tiles with a small set of floating controls.
  Widget mapCanvas() {
    return LayoutBuilder(builder: (context, constraints) {
      final shops = matchingShops;
      // The map can sit behind the status bar, but its controls cannot.
      final topInset = MediaQuery.paddingOf(context).top;
      final compact = constraints.maxHeight - topInset < 280;
      final map = Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: selectedPlace?.point ??
                    (selectedShop != null ? position(selectedShop!) :
                    widget.currentLocation ?? (shops.isEmpty ? kathmandu : position(shops.first))),
                initialZoom: selectedPlace != null || selectedShop != null ? 15 : 14,
                initialCameraFit: selectedPlace == null && selectedShop == null &&
                    widget.currentLocation == null
                    ? fitShops(shops, constraints.maxHeight) : null,
                minZoom: 3,
                maxZoom: 19,
                backgroundColor: AppColors.muted,
                backgroundGridOptions: null,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                // Update the area automatically after panning, zooming or resizing.
                onMapReady: () {
                  mapReady = true;
                  if (query.isNotEmpty) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && mapReady && !movedByCustomer && query.isNotEmpty) centerMap();
                    });
                  }
                  updateArea();
                },
                onPositionChanged: (_, hasGesture) {
                  if (hasGesture) keepCamera();
                  updateArea();
                },
                onMapEvent: (event) {
                  if (event is MapEventNonRotatedSizeChange) updateArea();
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.haircut_appointment_booking_system',
                  maxNativeZoom: 19,
                  reset: reloadTiles.stream,
                  evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
                  errorTileCallback: (_, error, stackTrace) => onTileError(error),
                ),
                MarkerLayer(markers: markers),
              ],
            ),
          ),
          if (!compact)
            Positioned(top: topInset + 12, left: 14, right: 14,
              child: Column(children: [searchBar(), const SizedBox(height: 8), areaLabel()]),
            ),
          // The location button refreshes GPS and moves the map to the blue dot.
          Positioned(right: 14, bottom: 36,
            child: Material(
              color: AppColors.surface,
              shape: const CircleBorder(),
              elevation: 2,
              child: IconButton(
                tooltip: 'My location',
                onPressed: widget.locating ? null : locateMe,
                icon: widget.locating
                    ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(widget.currentLocation == null
                    ? Icons.location_searching_rounded : Icons.my_location_rounded,
                    color: AppColors.primary),
              ),
            ),
          ),
          if (tileError)
            Positioned(left: 12, right: 74, bottom: 36,
              child: Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                child: Padding(padding: const EdgeInsets.all(8),
                  child: Row(children: [
                    const Expanded(child: Text('Map tiles could not load', style: TextStyle(fontSize: 12))),
                    TextButton(onPressed: retryMap, child: const Text('Retry')),
                  ]),
                ),
              ),
            ),
          // Keep the credits visible and clearly label demo data.
          Positioned(left: 6, right: 6, bottom: 4,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                if (widget.isDemo)
                  const ColoredBox(color: AppColors.surface,
                    child: Padding(padding: EdgeInsets.all(3),
                        child: Text('Sample shops', style: TextStyle(fontSize: 10))),
                  ),
                Material(
                  color: AppColors.surface,
                  child: InkWell(
                    onTap: () => openLink(Uri.parse('https://www.openstreetmap.org/copyright'), 'Could not open map credits.'),
                    child: const Padding(padding: EdgeInsets.all(3),
                        child: Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 10))),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
      // On a short screen, put the controls above the map to leave room for pins.
      return Column(children: [
        if (compact)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.50),
            child: SingleChildScrollView(
              padding: EdgeInsets.only(top: topInset),
              child: Column(children: [searchBar(), areaLabel()]),
            ),
          ),
        Expanded(child: map),
      ]);
    });
  }

  // Keep the preview separate from the map so it never covers the attribution.
  Widget mapView() {
    final shop = selectedShop;
    // Give the map its full space until a marker is selected.
    final showPreview = shop != null;
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 640;
      final card = Padding(
        padding: const EdgeInsets.all(12),
        child: shop == null ? emptyMessage() : preview(shop, canClose: true),
      );
      return Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        children: [
          Expanded(child: mapCanvas()),
          if (showPreview && wide)
            SizedBox(width: 290, child: SingleChildScrollView(child: card))
          else if (showPreview)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.40),
              child: SingleChildScrollView(child: card),
            ),
        ],
      );
    });
  }

  // Both views use the same search and area, not a separate shop list.
  Widget listView() {
    final shops = visibleShops;
    return CustomScrollView(
      key: const PageStorageKey('customer-map-shop-list'),
      slivers: [
        SliverToBoxAdapter(child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Keep the list search bar below the system status bar too.
            Padding(
              padding: EdgeInsets.fromLTRB(
                12, MediaQuery.paddingOf(context).top + 12, 12, 12,
              ),
              child: searchBar(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${shops.length} ${shops.length == 1 ? 'shop' : 'shops'} in this area',
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    shops.isEmpty
                        ? 'Try a different map area or search.'
                        : 'Tap a pin to view that shop on the map.',
                    style: const TextStyle(color: AppColors.secondary, fontSize: 13),
                  ),
                  if (widget.isDemo)
                    const Text('Sample shops',
                        style: TextStyle(color: AppColors.secondary, fontSize: 12)),
                ],
              ),
            ),
          ],
        )),
        // Keep the list scrollable on small screens and reuse the US13 card.
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          sliver: SliverList(delegate: SliverChildBuilderDelegate( (context, index) {
            if (shops.isEmpty) {
              return Column(
                children: [
                  emptyMessage(),
                  TextButton.icon(
                    onPressed: toggleView,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Return to map'),
                  ),
                ],
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: preview(shops[index]),
            );
          }, childCount: shops.isEmpty ? 1 : shops.length,
          )),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Use a transparent status bar with readable dark icons over the map.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
      ),
      // Keep the existing glass navbar and leave room for the shop preview.
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: IndexedStack(
          index: showList ? 1 : 0,
          sizing: StackFit.expand,
          children: [mapView(), listView()],
        ),
      ),
    );
  }
}