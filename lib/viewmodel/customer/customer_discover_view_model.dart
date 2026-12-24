import 'dart:async';

import 'package:flutter/foundation.dart' show ChangeNotifier, ValueChanged;
import 'package:flutter/widgets.dart' show TextEditingController, WidgetsBinding;
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../model/shared/shop_model.dart';
import '../../repo/customer/customer_appointments_repo.dart';
import '../../repo/shared/review_repo.dart';
import '../../utils/customer/customer_location.dart';
import '../../utils/customer/customer_place_search.dart';
import '../../utils/shared/app_preferences.dart';
import '../../viewmodel/shared/shop_view_model.dart';
import '../../widgets/customer/customer_shop_filter_sheet.dart';

class CustomerDiscoverViewModel extends ChangeNotifier {
  CustomerDiscoverViewModel(this.shopModel);

  final ShopViewModel shopModel;
  final searchController = TextEditingController();
  bool _disposed = false;
  ValueChanged<String>? onMessage;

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
  bool get _all => browseAll || currentLocation == null || hasSearch;
  String get kmLabel => '${_radius == _radius.roundToDouble() ? _radius.toInt() : _radius} km';

  String? locationMessage;
  ShopFilters filters = const ShopFilters();
  final _reviewRepo = CustomerReviewRepo();
  final _ratings = <String, ShopReviewFeed>{};
  final _ratingSubscriptions = <String, StreamSubscription<ShopReviewFeed>>{};
  final _ratingErrors = <String>{};
  bool _ratingSyncScheduled = false;
  final _recentIds = <String>[];
  Future<void> _recentWrites = Future<void>.value();
  Future<void> _noticeWrites = Future<void>.value();
  final readNotices = <String>{};
  CustomerAppointmentsResult? _history;
  StreamSubscription<CustomerAppointmentsResult>? _historySubscription;
  bool noticeReadReady = false;

  final _ratingTimers = <String, Timer>{};

  void clearRatingListeners() {
    for (final timer in _ratingTimers.values) {
      timer.cancel();
    }
    _ratingTimers.clear();
    for (final sub in _ratingSubscriptions.values) {
      unawaited(sub.cancel());
    }
    _ratingSubscriptions.clear();
    _ratings.clear();
    _ratingErrors.clear();
  }

  // Both carousels use the same list of reviews.
  void scheduleRatingSync() {
    if (_ratingSyncScheduled) return;
    _ratingSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ratingSyncScheduled = false;
      if (_disposed) return;
      _syncRatings();
    });
  }

  void _syncRatings() {
    final uid = favouriteAccountId;
    final wanted = <String>{};
    if (uid != null && (filters.needsRatings || showPicks)) {
      final source = filters.needsRatings ? publishedShops : shops;
      for (final shop in source) {
        if (shop.acceptingClients) wanted.add(shop.placeId);
      }
    }
    for (final id in _ratingSubscriptions.keys.toList()) {
      if (wanted.contains(id)) continue;
      _ratingTimers.remove(id)?.cancel();
      unawaited(_ratingSubscriptions.remove(id)!.cancel());
      _ratings.remove(id);
      _ratingErrors.remove(id);
    }
    for (final id in wanted) {
      if (_ratingSubscriptions.containsKey(id)) continue;
      // A slow shop must not keep the whole results list loading.
      _ratingTimers[id] = Timer(const Duration(seconds: 10), () {
        _ratingTimers.remove(id);
        if (_disposed || uid != favouriteAccountId || _ratings.containsKey(id)) return;
        _ratingErrors.add(id);
        notifyListeners();
      });
      _ratingSubscriptions[id] = _reviewRepo.watchShopReviews(id).listen((feed) {
        if (_disposed || favouriteAccountId != uid || !_ratingSubscriptions.containsKey(id)) return;
        _ratingTimers.remove(id)?.cancel();
        _ratingErrors.remove(id);
        _ratings[id] = feed;
        notifyListeners();
      }, onError: (Object error) {
        if (_disposed || favouriteAccountId != uid || !_ratingSubscriptions.containsKey(id)) return;
        _ratingTimers.remove(id)?.cancel();
        _ratingErrors.add(id);
        notifyListeners();
      });
    }
  }

  void retryRatings() {
    clearRatingListeners();
    notifyListeners();
  }

  List<String> get ratingIds {
    if ((!filters.needsRatings && !showPicks) || discoverLoading || shopDataError) {
      return [];
    }
    return shops.where((shop) => shop.acceptingClients).map((shop) => shop.placeId).toList();
  }

  bool waitingFor(String id) => !_ratings.containsKey(id) && !_ratingErrors.contains(id);
  bool cachedRating(String id) => _ratings[id]?.isCached == true;
  bool failedRating(String id) => _ratingErrors.contains(id);

  // Reset account data before loading the next customer's saved shops.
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
    clearRatingListeners();
    filters = const ShopFilters();
    _recentIds.clear();
    readNotices.clear();
    noticeReadReady = false;
    favouriteAccountId = userId;
    if (userId != null) {
      watchHistory(userId);
      unawaited(loadPersonalData(userId));
    }
    favouriteIds.clear();
    favouritesReady = false;
    favouritesLoading = userId != null;
    if (userId != null) loadFavourites(userId);
  }

  Future<void> loadFavourites(String userId) async {
    try {
      // Finish any pending save before reading the saved list again.
      await favouriteWrites;
      final saved = await AppPreferences.getFavourites(userId);
      if (_disposed || favouriteAccountId != userId) return;
      favouritesReady = true;
      favouriteIds.addAll(saved);
      favouritesLoading = false;
      notifyListeners();
    } catch (_) {
      if (_disposed || favouriteAccountId != userId) return;
      favouritesLoading = false;
      notifyListeners();
      onMessage?.call('Favourites could not be loaded. New favourites will only '
          'be available during this session.');
    }
  }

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
        if (!_disposed && favouriteAccountId == userId) {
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

  Future<void> loadPersonalData(String uid) async {
    try {
      await _recentWrites;
      await _noticeWrites;
      final recent = await AppPreferences.getRecentShops(uid);
      final read = await AppPreferences.getReadNotices(uid);
      if (_disposed || favouriteAccountId != uid) return;
      // Preserve any new taps made while preferences were loading.
      _recentIds.addAll(recent.where((id) => !_recentIds.contains(id)));
      if (_recentIds.length > 10) _recentIds.removeRange(10, _recentIds.length);
      readNotices.addAll(read);
      noticeReadReady = true;
      notifyListeners();
    } catch (_) {
      if (!_disposed && favouriteAccountId == uid) {
        noticeReadReady = true;
        notifyListeners();
      }
    }
  }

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

  void watchHistory(String uid) {
    _historySubscription = CustomerAppointmentsRepo().watchMyAppointments(uid).listen((result) {
      if (!_disposed && favouriteAccountId == uid) {
        _history = result;
        notifyListeners();
      }
    }, onError: (Object error) {
      if (!_disposed && favouriteAccountId == uid) {
        _history = null;
        notifyListeners();
      }
    });
  }

  void markRead(Iterable<String> ids) {
    final uid = favouriteAccountId;
    if (uid == null) return;
    readNotices.addAll(ids);
    notifyListeners();
    final saved = {...readNotices};
    _noticeWrites = _noticeWrites.then((_) async {
      try {
        await AppPreferences.saveReadNotices(uid, saved);
      } catch (_) {
        // Keep read notices for this session.
      }
    });
  }

  void setSearch(String query) {
    searchController.text = query;
    notifyListeners();
  }

  void setFilters(ShopFilters value) {
    filters = value;
    notifyListeners();
  }

  void clearFilters() => setFilters(const ShopFilters());

  void resetSearch() {
    searchController.clear();
    clearFilters();
  }

  void showAllShops() {
    browseAll = true;
    notifyListeners();
  }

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
    if (!_all) {
      results.removeWhere((shop) => shopDistanceKm(location, shop)! > _radius);
    }
    results.sort((a, b) => shopDistanceKm(location, a)!
        .compareTo(shopDistanceKm(location, b)!));
    return results;
  }

  bool get onlySorting => filters.serviceIds.isEmpty && filters.maxPrice == null &&
      !filters.favouritesOnly && filters.minimumRating == null;

  List<ShopModel> get searchableShops => filters.apply(publishedShops, '', ratings: _ratings);

  List<ShopModel> get filteredShops =>
      filters.apply(shops, searchController.text, ratings: _ratings);

  List<ShopModel> rankShops(List<ShopModel> matches) {
    final results = matches.toList();
    final position = {for (var i = 0; i < results.length; i++) results[i].placeId: i};
    final visits = _history?.appointments;
    final preferred = <String>{
      if (visits != null)
        for (final visit in visits)
          if (visit.canRepeat) ...visit.serviceIds,
    };
    // Give new shops a starting score until they get reviews.
    double score(ShopModel shop) {
      final feed = _ratings[shop.placeId];
      final count = feed?.count ?? 0;
      final rating = ((feed?.average ?? 0) * count + 10.5) / (count + 3);
      return rating + (shop.isFavourite ? 0.15 : 0) +
          (shop.services.any(preferred.contains) ? 0.2 : 0);
    }
    final scores = {for (final shop in results) shop.placeId: score(shop)};
    results.sort((a, b) {
      final order = scores[b.placeId]!.compareTo(scores[a.placeId]!);
      return order != 0 ? order : position[a.placeId]!.compareTo(position[b.placeId]!);
    });
    return results;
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
    await shopModel.loadShops();
  }

  // Only use a recent GPS reading if permission is still granted.
  Future<LatLng?> recentDeviceLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }
      final position = await Geolocator.getLastKnownPosition()
          .timeout(const Duration(seconds: 2));
      if (position == null) return null;
      final age = DateTime.now().difference(position.timestamp);
      if (age.isNegative || age > const Duration(minutes: 2) ||
          !position.accuracy.isFinite || position.accuracy < 0 ||
          position.accuracy > 1000 ||
          !position.latitude.isFinite || !position.longitude.isFinite ||
          position.latitude.abs() > 90 || position.longitude.abs() > 180 ||
          (position.latitude == 0 && position.longitude == 0)) {
        return null;
      }
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      // A missing device cache must not stop the fresh location request.
      return null;
    }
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
      recent = await recentDeviceLocation();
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
      notifyListeners();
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
      locationMessage = _deviceLocation != null
          ? 'Could not refresh GPS. Using your last known location.'
          : error is StateError
          ? error.message.toString()
          : 'Could not get your location. Tap refresh or check GPS.';
      notifyListeners();
      return _deviceLocation;
    } finally {
      if (!_disposed) {
        locating = false;
        notifyListeners();
      }
    }
  }

  // Only open device settings when the customer chooses to do so.
  Future<void> openLocationSettings() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  // The map still uses device GPS for directions.
  void chooseLocation(CustomerPlace? place) {
    _pin = place;
    searchController.clear();
    browseAll = false;
    notifyListeners();
    if (place == null && !locating) unawaited(locateCustomer());
  }

  Future<void> _restoreRadius(String uid, int version) async {
    try {
      final prefs = await AppPreferences.getPreferences();
      final value = prefs.getDouble('discover.radius.$uid');
      if (_disposed || version != _radiusVersion || favouriteAccountId != uid ||
          value == null || !value.isFinite || value <= 0) {
        return;
      }
      _radius = value;
      notifyListeners();
    } catch (_) {
      // Keep the standard distance if local preferences are unavailable.
    }
  }

  Future<void> setRadius(double result) async {
    final uid = favouriteAccountId;
    final version = ++_radiusVersion;
    searchController.clear();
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
      if (!_disposed && uid == favouriteAccountId) {
        onMessage?.call('Distance updated for this session only.');
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    onMessage = null;
    unawaited(_historySubscription?.cancel());
    clearRatingListeners();
    searchController.dispose();
    super.dispose();
  }
}