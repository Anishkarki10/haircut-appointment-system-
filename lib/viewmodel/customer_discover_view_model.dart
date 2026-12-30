// Used by Customer · Discover and Map.
// Shares search, radius, ratings and favourites while the customer changes tabs.
// Keeps the Discover location, shops, filters, favourites and recent bookings together.
import 'dart:async';

import 'package:flutter/foundation.dart' show ChangeNotifier, ValueChanged;
import 'package:flutter/widgets.dart' show TextEditingController, WidgetsBinding;
import 'package:latlong2/latlong.dart' show LatLng;

import '../model/shop_model.dart';
import '../repo/customer_appointments_repo.dart';
import '../repo/customer_listing_repo.dart';
import '../repo/customer_discover_location_repo.dart';
import '../repo/customer_discover_ratings_repo.dart';
import '../utils/customer/customer_location.dart';
import '../utils/customer/customer_place_search.dart';
import '../utils/shared/app_preferences.dart';
import 'shop_view_model.dart';
import '../model/customer_shop_filters.dart';

class CustomerDiscoverViewModel extends ChangeNotifier {
  CustomerDiscoverViewModel(this.shopModel);

  final ShopViewModel shopModel;
  final searchController = TextEditingController();
  bool _disposed = false;
  ValueChanged<String>? onMessage;

  // Reset both shop lists when the customer changes the search.
  int listVersion = 0;

  bool get hasSearch => searchController.text.trim().isNotEmpty;
  LatLng? get deviceLocation => _deviceLocation;
  CustomerPlace? get pin => _pin;
  double get radius => _radius;
  CustomerAppointmentsResult? get history => _history;

  // Save shop IDs separately for each customer on this device.
  final Set<String> favouriteIds = {};
  String? favouriteAccountId;
  bool favouritesLoading = false;
  bool favouritesReady = false;
  Future<void> favouriteWrites = Future<void>.value();

  // Keep the browsing pin separate from the GPS origin used for directions.
  LatLng? _deviceLocation;
  CustomerPlace? _pin;
  LatLng? get currentLocation => _pin?.point ?? _deviceLocation;
  bool locating = false;
  bool usingLastKnownLocation = false;
  // Show the shimmer on the first frame.
  bool initialLoading = true;
  bool browseAll = false;
  double _radius = nearbyRadiusKm;
  int _radiusVersion = 0;
  bool get showPicks => !hasSearch && onlySorting;
  String get kmLabel => '${_radius == _radius.roundToDouble() ? _radius.toInt() : _radius} km';

  String? locationMessage;
  ShopFilters filters = const ShopFilters();
  // Reuse CustomerDiscoverLocationRepo from customer_discover_location_repo.dart.
  final locationRepo = CustomerDiscoverLocationRepo();
  // Reuse CustomerDiscoverRatingsRepo from customer_discover_ratings_repo.dart.
  final ratings = CustomerDiscoverRatingsRepo();
  bool _ratingSyncScheduled = false;
  final _recentIds = <String>[];
  Future<void> _recentWrites = Future<void>.value();
  CustomerAppointmentsResult? _history;
  StreamSubscription<CustomerAppointmentsResult>? _historySubscription;

  // Load dates once per account and again on refresh, never once per card.
  final listingRepo = CustomerListingRepo();
  Map<String, DateTime> listingDates = {};
  bool datesLoading = false;
  bool datesFailed = false;
  int _dateRequest = 0;

  List<ShopModel> newListings(List<ShopModel> shops) =>
      CustomerListingRepo.newest(shops, listingDates, DateTime.now());

  Future<void> loadDates() async {
    final uid = favouriteAccountId;
    if (uid == null || _disposed) return;
    final request = ++_dateRequest;
    datesLoading = true;
    datesFailed = false;
    try {
      final dates = await listingRepo.loadDates(uid);
      if (isCurrentAccount(uid) && request == _dateRequest) listingDates = dates;
    } catch (_) {
      if (isCurrentAccount(uid) && request == _dateRequest) datesFailed = true;
    } finally {
      if (isCurrentAccount(uid) && request == _dateRequest) {
        datesLoading = false;
        notifyListeners();
      }
    }
  }

  // All four sections share the same rating feeds.
  void scheduleRatingSync() {
    if (_ratingSyncScheduled) return;
    _ratingSyncScheduled = true;
    // Wait until the current frame finishes before loading or updating the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ratingSyncScheduled = false;
      if (_disposed) return;
      _syncRatings();
    });
  }

  // Keeps listeners only for shops that currently need ratings.
  void _syncRatings() {
    final uid = favouriteAccountId;
    final wanted = <String>{};
    if (uid != null && (filters.needsRatings || showPicks)) {
      final source = publishedShops;
      for (final shop in source) {
        if (shop.acceptingClients) wanted.add(shop.placeId);
      }
    }
    ratings.sync(wanted, notifyListeners);
  }

  // Retries the failed rating loads.
  void retryRatings() {
    ratings.clear();
    notifyListeners();
  }

  List<String> get ratingIds {
    if ((!filters.needsRatings && !showPicks) || discoverLoading || shopDataError) {
      return [];
    }
    return publishedShops.where((shop) => shop.acceptingClients).map((shop) => shop.placeId).toList();
  }

  // Checks if a shop rating is still loading.
  bool waitingFor(String id) => !ratings.feeds.containsKey(id) && !failedRating(id);
  // Checks if the displayed shop rating came from the cache.
  bool cachedRating(String id) => ratings.feeds[id]?.isCached == true;
  // Checks if the rating load failed.
  bool failedRating(String id) => ratings.errors.contains(id);

  // Choose the heading text from the active filters and search.
  String get sectionTitle {
    if (hasSearch) return 'Search results';
    if (browseAll) return 'All shops';
    if (currentLocation == null && !discoverLoading) return 'All shops';
    return 'Nearby';
  }

  // Ignore results from an account that has already signed out.
  bool isCurrentAccount(String uid) => !_disposed && favouriteAccountId == uid;

  // Reset account data before loading the next customer's saved shops.
  // Clear the previous customer’s history before loading the next account.
  void loadAccount(String? userId) {
    if (userId == favouriteAccountId) return;
    _pin = null;
    searchController.clear();
    browseAll = false;
    _radius = nearbyRadiusKm;
    _radiusVersion++;
    if (userId != null) unawaited(_restoreRadius(userId, _radiusVersion));

    unawaited(_historySubscription?.cancel());
    _history = null;
    ratings.clear();
    filters = const ShopFilters();
    _recentIds.clear();
    listingDates = {};
    datesFailed = false;
    datesLoading = false;
    favouriteAccountId = userId;
    if (userId != null) {
      unawaited(loadDates());
      watchHistory(userId);
      unawaited(loadPersonalData(userId));
    }
    favouriteIds.clear();
    favouritesReady = false;
    favouritesLoading = userId != null;
    if (userId != null) loadFavourites(userId);
  }

  // Loads saved favourites after pending writes are finished.
  Future<void> loadFavourites(String userId) async {
    try {
      // Finish any pending save before reading the saved list again.
      await favouriteWrites;
      // Use the shared AppPreferences helper from app_preferences.dart.
      final saved = await AppPreferences.getFavourites(userId);
      if (!isCurrentAccount(userId)) return;
      favouritesReady = true;
      favouriteIds.addAll(saved);
      favouritesLoading = false;
      notifyListeners();
    } catch (_) {
      if (!isCurrentAccount(userId)) return;
      favouritesLoading = false;
      notifyListeners();
      onMessage?.call('Favourites could not be loaded. New favourites will only '
          'be available during this session.');
    }
  }

  // Updates the favourite state of the selected shop.
  void toggleFavourite(ShopModel shop) {
    final userId = favouriteAccountId;
    if (userId == null || favouritesLoading) return;

    if (favouriteIds.contains(shop.placeId)) {
      favouriteIds.remove(shop.placeId);
    } else {
      favouriteIds.add(shop.placeId);
    }
    shop.isFavourite = favouriteIds.contains(shop.placeId);
    notifyListeners();
    if (!favouritesReady) return;
    final saved = favouriteIds.toList();

    // Save in tap order so quick taps cannot overwrite newer choices.
    favouriteWrites = favouriteWrites.then((_) async {
      try {
        await AppPreferences.saveFavourites(userId, saved);
      } catch (_) {
        if (isCurrentAccount(userId)) {
          onMessage?.call('Your favourites changed for this session, but could '
              'not be saved on this device.');
        }
      }
    });
  }

  List<ShopModel> get recentShops {
    final byId = {for (final shop in publishedShops) shop.placeId: shop};
    return _recentIds.map((id) => byId[id]).whereType<ShopModel>().take(10).toList();
  }

  // Loads recent shops and other saved customer data.
  Future<void> loadPersonalData(String uid) async {
    try {
      await _recentWrites;
      final recent = await AppPreferences.getRecentShops(uid);
      if (!isCurrentAccount(uid)) return;
      // Preserve any new taps made while preferences were loading.
      _recentIds.addAll(recent.where((id) => !_recentIds.contains(id)));
      if (_recentIds.length > 10) _recentIds.removeRange(10, _recentIds.length);
      notifyListeners();
    } catch (_) {
      if (isCurrentAccount(uid)) {
        notifyListeners();
      }
    }
  }

  // Adds a shop to the customer's recent list.
  // Move the most recent visit to the front without showing the same shop twice.
  void rememberShop(ShopModel shop) {
    final uid = favouriteAccountId;
    if (uid == null) return;
    _recentIds.remove(shop.placeId);
    _recentIds.insert(0, shop.placeId);
    if (_recentIds.length > 10) _recentIds.removeLast();
    notifyListeners();
    final saved = [..._recentIds];
    _recentWrites = _recentWrites.then((_) async {
      try {
        // Merge existing history if it had not finished loading yet.
        final existing = await AppPreferences.getRecentShops(uid);
        await AppPreferences.saveRecentShops(uid, [...saved, ...existing.where((id) => !saved.contains(id))]);
      } catch (_) { /* Recent views are optional. */ }
    });
  }

  // Listens to appointment history for recommendations and rebooking.
  void watchHistory(String uid) {
    _historySubscription = CustomerAppointmentsRepo().watchMyAppointments(uid).listen((result) {
      if (isCurrentAccount(uid)) {
        _history = result;
        notifyListeners();
      }
    }, onError: (Object error) {
      if (isCurrentAccount(uid)) {
        _history = null;
        notifyListeners();
      }
    });
  }

  // Updates the search text and refreshes the shop list.
  void setSearch(String query) {
    listVersion++;
    searchController.text = query;
    notifyListeners();
  }

  // Applies the selected filters and resets the shop list position.
  void setFilters(ShopFilters value) {
    listVersion++;
    filters = value;
    notifyListeners();
  }

  // Returns to the default shop filters.
  void clearFilters() => setFilters(const ShopFilters());

  // Clears the current search or map selection.
  void resetSearch() {
    searchController.clear();
    clearFilters();
  }

  // Removes the nearby distance restriction.
  void showAllShops() {
    listVersion++;
    browseAll = true;
    notifyListeners();
  }

  // Updates the service filters without clearing the other filters.
  void applyServices(List<String> ids) {
    setFilters(ShopFilters(
      sort: filters.sort,
      serviceIds: ids,
      maxPrice: filters.maxPrice,
      favouritesOnly: filters.favouritesOnly,
      minimumRating: filters.minimumRating,
    ));
  }

  // Service selections have their own clear button beside the picker.
  int get otherFilterCount =>
      filters.activeCount - (filters.serviceIds.isEmpty ? 0 : 1);
  // Keep the last successful shop list visible during a refresh.
  bool get shopDataLoading {
    return initialLoading || (shopModel.loading && !shopModel.loaded);
  }

  bool get shopDataError => !shopModel.loaded;

  bool get discoverLoading => shopDataLoading || favouritesLoading ||
      (locating && currentLocation == null && !browseAll &&
          !hasSearch);

  // Use the saved list only after the first successful request.
  List<ShopModel> get publishedShops {
    if (shopDataLoading || shopDataError) return [];
    final results = shopModel.shops.where(hasShopLocation).toList();
    // Reapply saved hearts whenever Firestore returns new shop objects.
    for (final shop in results) {
      shop.isFavourite = favouriteIds.contains(shop.placeId);
    }
    return results;
  }

  // Saved shops are not limited by the current search or nearby radius.
  List<ShopModel> get favouriteShops => publishedShops
      .where((shop) => favouriteIds.contains(shop.placeId)).toList();

  // Sort by distance before applying the customer's chosen filters.
  List<ShopModel> get shops {
    final location = currentLocation;
    final results = publishedShops;
    if (location == null) return results;
    // Calculate distance once for each shop.
    final distances = <String, double>{};
    final nearby = <ShopModel>[];
    for (final shop in results) {
      final distance = shopDistanceKm(location, shop);
      if (distance == null) continue;
      if (browseAll || hasSearch || distance <= radius) {
        distances[shop.placeId] = distance;
        nearby.add(shop);
      }
    }
    nearby.sort((a, b) => distances[a.placeId]!.compareTo(distances[b.placeId]!));
    return nearby;
  }

  bool get onlySorting => filters.serviceIds.isEmpty && filters.maxPrice == null &&
      !filters.favouritesOnly && filters.minimumRating == null;

  List<ShopModel> get searchableShops => filters.apply(publishedShops, '', ratings: ratings.feeds, location: currentLocation);

  List<ShopModel> get filteredShops =>
      filters.apply(publishedShops, searchController.text, ratings: ratings.feeds, location: currentLocation);

  // Only Nearby follows the chosen radius. The other rows include every area.
  List<ShopModel> nearbyMatches(List<ShopModel> matches) {
    if (currentLocation == null) return [];
    final ids = matches.map((shop) => shop.placeId).toSet();
    return shops.where((shop) => ids.contains(shop.placeId)).toList();
  }

  // A completed booking tells us which services the customer likes.
  // Rank a copy so the original distance order still works in Nearby.
  List<ShopModel> rankShops(List<ShopModel> matches) {
    final preferred = <String>{};
    for (final visit in history?.appointments ?? []) {
      if (visit.canRepeat) {
        preferred.addAll(visit.serviceIds);
      }
    }

    final results = matches.toList();
    final scores = <String, double>{};
    final positions = <String, int>{};
    for (var i = 0; i < results.length; i++) {
      final shop = results[i];
      positions[shop.placeId] = i;
      scores[shop.placeId] = shopScore(shop, preferred);
    }

    // Keep the original order when two scores match.
    results.sort((a, b) {
      final order = scores[b.placeId]!.compareTo(scores[a.placeId]!);
      if (order != 0) return order;
      return positions[a.placeId]!.compareTo(positions[b.placeId]!);
    });
    return results;
  }

  // Calculates a recommendation score using the available review data.
  double shopScore(ShopModel shop, Set<String> preferred) {
    final feed = ratings.feeds[shop.placeId];
    final count = feed?.count ?? 0;
    final average = feed?.average ?? 0.0;
    // Start new shops at 3.5 stars for sorting only.
    var score = (average * count + 10.5) / (count + 3);
    if (shop.isFavourite) score += 0.15;
    if (shop.services.any(preferred.contains)) score += 0.2;
    return score;
  }

  // Load GPS and shops together.
  Future<void> loadDiscover() async {
    unawaited(locateCustomer());
    try {
      await shopModel.loadShops();
    } finally {
      if (!_disposed) {
        initialLoading = false;
        notifyListeners();
      }
    }
  }

  // Pulling down and tapping Discover share this server request.
  Future<void> refreshDiscover() async {
    if (initialLoading || shopModel.loading) return;
    if (_pin == null && !browseAll && !locating && !hasSearch) {
      unawaited(locateCustomer());
    }
    final dates = loadDates();
    await shopModel.loadShops();
    await dates;
  }

  // Use a recent reading immediately, then request a fresh GPS position.
  Future<LatLng?> locateCustomer() async {
    if (_disposed || locating) return _deviceLocation;
    locating = true;
    locationMessage = null;
    // Keep the last list on screen until this request resolves.
    usingLastKnownLocation = _deviceLocation != null;
    notifyListeners();
    LatLng? recent;
    try {
      recent = await locationRepo.recentDeviceLocation();
      if (_disposed) return null;
      if (recent != null && _deviceLocation == null) {
        _deviceLocation = recent;
        usingLastKnownLocation = true;
        notifyListeners();
      }

      LatLng location;
      try {
        location = await requestCustomerLocation();
      } on TimeoutException {
        // On a cold emulator boot, GPS may not be ready on the first attempt.
        // Retry once if we still have no position. Never retry permission errors.
        if (_disposed) return null;
        if (_deviceLocation != null) rethrow;
        location = await requestCustomerLocation();
      }
      if (_disposed) return null;
      _deviceLocation = location;
      usingLastKnownLocation = false;
      return location;
    } catch (error) {
      if (_disposed) return null;
      // Retain the recent reading only for a GPS timeout, not denied access.
      if (error is TimeoutException && recent != null) {
        _deviceLocation = recent;
        usingLastKnownLocation = true;
      } else {
        _deviceLocation = null;
        usingLastKnownLocation = false;
      }
      if (_deviceLocation != null) {
        locationMessage = 'Could not refresh GPS. Using your last known location.';
      } else if (error is StateError) {
        locationMessage = error.message.toString();
      } else {
        locationMessage = 'Could not get your location. Tap refresh or check GPS.';
      }
      return _deviceLocation;
    } finally {
      if (!_disposed) {
        locating = false;
        notifyListeners();
      }
    }
  }

  // Opens the location settings through the location repository.
  Future<void> openLocationSettings() => locationRepo.openLocationSettings();

  // The map still uses device GPS for directions.
  void chooseLocation(CustomerPlace? place) {
    listVersion++;
    _pin = place;
    searchController.clear();
    browseAll = false;
    notifyListeners();
    if (place == null && !locating) unawaited(locateCustomer());
  }

  // Loads the customer's saved search distance.
  Future<void> _restoreRadius(String uid, int version) async {
    try {
      final prefs = await AppPreferences.getPreferences();
      final value = prefs.getDouble('discover.radius.$uid');
      if (!isCurrentAccount(uid) || version != _radiusVersion ||
          value == null || !value.isFinite || value <= 0) {
        return;
      }
      listVersion++;
      _radius = value;
      notifyListeners();
    } catch (_) {
      // Keep the standard distance if local preferences are unavailable.
    }
  }

  // Updates the search distance and saves it for this customer.
  Future<void> setRadius(double result) async {
    final uid = favouriteAccountId;
    final version = ++_radiusVersion;
    searchController.clear();
    listVersion++;
    browseAll = result == 0;
    if (!browseAll) _radius = result;
    notifyListeners();
    if (!browseAll && currentLocation == null && !locating) unawaited(locateCustomer());
    if (uid == null || browseAll) return;
    try {
      final prefs = await AppPreferences.getPreferences();
      if (version != _radiusVersion) return;
      final saved = await prefs.setDouble('discover.radius.$uid', result);
      if (!saved) throw StateError('Distance not saved');
    } catch (_) {
      if (isCurrentAccount(uid)) {
        onMessage?.call('Distance updated for this session only.');
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    onMessage = null;
    unawaited(_historySubscription?.cancel());
    ratings.clear();
    // Release the controllers and listeners when this object is disposed.
    searchController.dispose();
    super.dispose();
  }
}