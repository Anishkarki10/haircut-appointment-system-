// Used by Customer · Map.
// Uses the same shop selection for the map pins, list and preview.
// Displays the published shops on the map and in the list view.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/customer_map_constants.dart';
import '../../constants/app_colors.dart';
import '../../utils/customer/customer_location.dart';
import '../../utils/customer/customer_place_search.dart';
import '../../utils/customer/map/customer_map_shop_utils.dart';
import '../../widgets/customer/map/customer_map_shop_preview.dart';
import '../../widgets/customer/map/customer_map_canvas.dart';
import '../../widgets/customer/map/customer_map_controls.dart';
import '../../widgets/customer/map/customer_map_header.dart';
import '../../widgets/customer/map/customer_map_list.dart';
import '../../widgets/customer/map/customer_map_markers.dart';
import '../../widgets/customer/map/customer_map_view.dart';
import '../../widgets/customer/map/customer_map_search_sheet.dart';
import '../../model/customer_map_search_result.dart';
import '../../widgets/customer/map/customer_map_directions_sheet.dart';
import '../../model/shop_model.dart';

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
  final CustomerMapSearchResult? initialSearch;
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

  // Remembers the map camera so switching tabs keeps the same view.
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

  // Use the same shops as Discover and filter them for the map.
  List<ShopModel> get searchableShops => mapSearchableShops(widget.shops);
  List<ShopModel> get matchingShops => mapMatchingShops(widget.shops, query);
  List<ShopModel> get visibleShops =>
      mapVisibleShops(matchingShops, visibleArea, widget.currentLocation);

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
  // A marker and a list item both select a shop for the same preview.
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
        mapController.move(mapShopPosition(shop), zoom ?? mapController.camera.zoom);
        updateArea();
      }
    });
  }

  // Hides the selected shop preview.
  void closePreview() {
    setState(() => selectedId = null);
  }

  // Fit all the shops in the map instead of zooming in on the first one.
  CameraFit? fitShops(List<ShopModel> shops, double height) {
    if (shops.length < 2 || height < 150) return null;
    return CameraFit.coordinates(
      coordinates: [for (final shop in shops) mapShopPosition(shop)],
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
      mapController.move(shops.isEmpty ? CustomerMapConstants.kathmandu : mapShopPosition(shops.first), 14);
    }
    updateArea();
  }

  // A location fix may arrive after the map has already opened.
  @override
  void didUpdateWidget(covariant CustomerMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (movedByCustomer || selectedId != null) return;
    if (query.isNotEmpty && oldWidget.shops.isEmpty && widget.shops.isNotEmpty) {
      // Wait until the current frame finishes before loading or updating the screen.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !movedByCustomer && query.isNotEmpty && !showList) centerMap();
      });
    }
    if (oldWidget.currentLocation == null && widget.currentLocation != null && !searching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !movedByCustomer && !showList && !searching) centerMap();
      });
    } else if (widget.currentLocation == null &&
        !oldWidget.shops.any(hasShopLocation) && widget.shops.any(hasShopLocation)) {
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
    // Release the controllers and listeners when this object is disposed.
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

  // Retries the failed map tile load.
  void retryMap() {
    setState(() => tileError = false);
    reloadTiles.add(null);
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
  // Switch between the map and list without clearing the search.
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

  // Uses AppMessage to show a message without repeating the message design.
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
    if (!hasShopLocation(shop)) {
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
      // Reuse CustomerMapDirectionsSheet from customer_map_directions_sheet.dart.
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
    // The screen may have closed while waiting for an async request.
    if (!mounted) return;
    try {
      if (await launchUrl(url, mode: LaunchMode.platformDefault)) return;
    } catch (_) {
      // Show an error instead of silently doing nothing.
    }
    if (mounted) showMessage('Could not open Maps. Install Google Maps or a browser.');
  }

  // Both views use this header so the search stays in sync.
  Widget searchBar() {
    // Reuse CustomerMapHeader from customer_map_header.dart.
    return CustomerMapHeader(
      label: searchLabel,
      showList: showList,
      onBack: widget.onBack,
      onSearch: searchShops,
      onClear: resetSearch,
      onToggleView: toggleView,
    );
  }

  // Displays the name of the selected map area.
  Widget areaLabel() {
    final count = visibleShops.length;
    String label = '$count ${count == 1 ? 'shop' : 'shops'} in this area';
    if (widget.shopsLoading) {
      label = 'Loading shops…';
    } else if (visibleArea == null) {
      label = 'Finding shops in view…';
    } else if (matchingShops.isEmpty && query.isNotEmpty) {
      label = 'No matching shops';
    } else if (count == 0) {
      label = 'No shops in this area';
    }
    final showSettings = widget.currentLocation == null &&
        !widget.locating && widget.locationMessage != null;
    // Reuse CustomerMapAreaLabel from customer_map_header.dart.
    return CustomerMapAreaLabel(
      label: label,
      shopsError: !widget.shopsLoading && widget.shopsError,
      onRefresh: widget.onRefreshShops,
      onLocationSettings: showSettings ? widget.onLocationSettings : null,
    );
  }

  // Reuse the existing card and its booking/directions actions.
  Widget preview(ShopModel shop, {bool canClose = false}) {
    // Reuse CustomerMapShopPreview from customer_map_shop_preview.dart.
    return CustomerMapShopPreview(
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

  // The map and list use the same selected shop and search state.
  MapOptions mapOptions(double height) {
    final shops = matchingShops;
    return MapOptions(
      initialCenter: selectedPlace?.point ??
          (selectedShop != null ? mapShopPosition(selectedShop!) :
          widget.currentLocation ?? (shops.isEmpty ? CustomerMapConstants.kathmandu : mapShopPosition(shops.first))),
      initialZoom: selectedPlace != null || selectedShop != null ? 15 : 14,
      initialCameraFit: selectedPlace == null && selectedShop == null &&
          widget.currentLocation == null
          ? fitShops(shops, height) : null,
      minZoom: 3,
      maxZoom: CustomerMapConstants.maxZoom,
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
    );
  }

  Widget mapView() {
    final shop = selectedShop;
    // Reuse CustomerMapView from customer_map_view.dart.
    return CustomerMapView(
      // Reuse CustomerMapCanvas from customer_map_canvas.dart.
      buildMap: (height) => CustomerMapCanvas(
        controller: mapController,
        options: mapOptions(height),
        reloadTiles: reloadTiles.stream,
        onTileError: onTileError,
        markers: customerMapMarkers(
          matchingShops: matchingShops,
          selectedShop: shop,
          location: widget.currentLocation,
          searchedPoint: selectedPlace?.point,
          isDemo: widget.isDemo,
          onSelect: selectShop,
        ),
      ),
      header: searchBar(),
      areaLabel: areaLabel(),
      // Reuse CustomerMapLocationButton from customer_map_controls.dart.
      locationButton: CustomerMapLocationButton(
        locating: widget.locating,
        hasLocation: widget.currentLocation != null,
        onLocate: locateMe,
      ),
      tileWarning: tileError ? CustomerMapTileError(onRetry: retryMap) : null,
      // Reuse CustomerMapCredits from customer_map_controls.dart.
      credits: CustomerMapCredits(
        isDemo: widget.isDemo,
        onTap: () => openLink(
          Uri.parse(CustomerMapConstants.creditsUrl),
          'Could not open map credits.',
        ),
      ),
      preview: shop == null ? null : preview(shop, canClose: true),
    );
  }

  Widget listView() {
    // Reuse CustomerMapList from customer_map_list.dart.
    return CustomerMapList(
      shops: visibleShops,
      header: searchBar(),
      buildShop: (shop) => preview(shop),
      // Reuse CustomerMapEmptyMessage from customer_map_list.dart.
      emptyMessage: CustomerMapEmptyMessage(
        shopsLoading: widget.shopsLoading,
        shopsError: widget.shopsError,
        onRefresh: widget.onRefreshShops,
        onClear: searching ? resetSearch : null,
      ),
      onReturnMap: toggleView,
      isDemo: widget.isDemo,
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