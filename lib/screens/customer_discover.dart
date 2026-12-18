// Main customer tabs, shop search and profile navigation.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../model/user_model.dart';
import '../model/customer_appointment.dart';
import '../repo/customer_appointments_repo.dart';
import '../repo/customer_review_repo.dart';
import 'customer_notifications_screen.dart';
import 'customer_appointment_details_screen.dart';
import '../viewmodel/shop_view_model.dart';
import '../viewmodel/user_view_model.dart';
import '../viewmodel/registration_review_view_model.dart';

import '../constants/app_colors.dart';
import '../utils/app_validators.dart';
import '../widgets/app_message.dart';
import '../utils/customer_location.dart';
import '../utils/customer_place_search.dart';
import '../repo/workspace_check.dart';
import '../utils/app_preferences.dart';

import '../widgets/custom_appbar.dart';
import '../widgets/custom_bottom_navbar.dart';
import '../widgets/shop_card.dart';
import '../widgets/shop_photo.dart';
import '../widgets/loading_shimmer.dart';
import '../widgets/shop_model.dart';
import '../widgets/shop_filter_sheet.dart';
import '../widgets/customer_map_search_sheet.dart';
import '../widgets/workplace_signin_sheet.dart';

import 'edit_profile_screen.dart';
import 'customer_profile_screen.dart';
import 'customer_favourites_screen.dart';
import 'customer_map_screen.dart';
import 'customer_booking_screen.dart';
import 'customer_appointments_screen.dart';
import 'login_screen.dart';
import 'barber_home_screen.dart';
import 'admin_review_registrations_screen.dart';
import '../barber_details_screen.dart';

class CustomerDiscoverScreen extends StatefulWidget {
  const CustomerDiscoverScreen({super.key});

  @override
  State<CustomerDiscoverScreen> createState() =>
      _CustomerDiscoverScreenState();
}

class _CustomerDiscoverScreenState
    extends State<CustomerDiscoverScreen> with WidgetsBindingObserver {

  final discoverRefreshKey = GlobalKey<RefreshIndicatorState>();
  final searchController = TextEditingController();
  final editProfileKey = GlobalKey<EditProfileScreenState>();

  int selectedIndex = 0;
  // Open each tab only on its first visit, then keep its state alive.
  final Set<int> visitedTabs = {0};
  int mapSearchVersion = 0;
  MapSearchResult? initialMapSearch;

  bool isEditingProfile = false;
  bool isSavingProfile = false;
  bool switchingWorkspace = false;

  // Save shop IDs separately for each customer on this device.
  final Set<String> favouriteIds = {};
  String? favouriteAccountId;
  bool showFavourites = false;
  bool favouritesLoading = false;
  bool favouritesReady = false;
  Future<void> favouriteWrites = Future<void>.value();

  // Both tabs share the same device location and published shops.
  LatLng? currentLocation;
  bool locating = false;
  bool usingLastKnownLocation = false;
  // Start loading before the first frame, not after it.
  bool initialLoading = true;
  bool browseAll = false;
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
  final _readNotices = <String>{};
  CustomerAppointmentsResult? _history;
  StreamSubscription<CustomerAppointmentsResult>? _historySubscription;
  Timer? _discoveryClock;
  bool _noticeReadReady = false;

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

  // Only load extra rating queries while rating filters are in use. Cards
  // share these subscriptions through CustomerReviewRepo.
  void scheduleRatingSync() {
    if (_ratingSyncScheduled) return;
    _ratingSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ratingSyncScheduled = false;
      if (!mounted) return;
      final uid = favouriteAccountId;
      final wanted = filters.needsRatings && uid != null
          ? publishedShops.where((s) => s.acceptingClients).map((s) => s.placeId).toSet()
          : <String>{};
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
          if (!mounted || uid != favouriteAccountId || _ratings.containsKey(id)) return;
          setState(() => _ratingErrors.add(id));
        });
        _ratingSubscriptions[id] = _reviewRepo.watchShopReviews(id).listen((feed) {
          if (!mounted || favouriteAccountId != uid || !_ratingSubscriptions.containsKey(id)) return;
          _ratingTimers.remove(id)?.cancel();
          setState(() {
            _ratingErrors.remove(id);
            _ratings[id] = feed;
          });
        }, onError: (Object error) {
          if (!mounted || favouriteAccountId != uid || !_ratingSubscriptions.containsKey(id)) return;
          _ratingTimers.remove(id)?.cancel();
          setState(() => _ratingErrors.add(id));
        });
      }
    });
  }

  Future<void> loadPersonalData(String uid) async {
    try {
      await _recentWrites;
      await _noticeWrites;
      final recent = await AppPreferences.getRecentShops(uid);
      final read = await AppPreferences.getReadNotices(uid);
      if (!mounted || favouriteAccountId != uid) return;
      setState(() {
        // Preserve any new taps made while preferences were loading.
        _recentIds.addAll(recent.where((id) => !_recentIds.contains(id)));
        if (_recentIds.length > 10) _recentIds.removeRange(10, _recentIds.length);
        _readNotices.addAll(read);
        _noticeReadReady = true;
      });
    } catch (_) {
      if (mounted && favouriteAccountId == uid) setState(() => _noticeReadReady = true);
    }
  }

  void rememberShop(ShopModel shop) {
    final uid = favouriteAccountId;
    if (uid == null) return;
    setState(() {
      _recentIds.remove(shop.placeId);
      _recentIds.insert(0, shop.placeId);
      if (_recentIds.length > 10) _recentIds.removeLast();
    });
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
      if (mounted && favouriteAccountId == uid) setState(() => _history = result);
    }, onError: (Object error) {
      if (mounted && favouriteAccountId == uid) setState(() => _history = null);
    });
  }

  List<CustomerNotice> get notices {
    final user = context.read<UserViewModel>().users;
    if (user == null || _history == null) return [];
    return customerNotices(_history!.appointments, reminders: user.appointmentReminders,
        changes: user.bookingChanges, now: DateTime.now());
  }

  void openNotifications() {
    final uid = favouriteAccountId;
    final user = context.read<UserViewModel>().users;
    if (uid == null || user == null || !_noticeReadReady) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerNotificationsScreen(
      uid: uid, reminders: user.appointmentReminders, changes: user.bookingChanges,
      readIds: {..._readNotices}, onRead: (ids) {
      if (!mounted || favouriteAccountId != uid) return;
      setState(() => _readNotices.addAll(ids));
      final saved = {..._readNotices};
      _noticeWrites = _noticeWrites.then((_) async {
        try { await AppPreferences.saveReadNotices(uid, saved); } catch (_) { /* Session read state remains. */ }
      });
    },
    )));
  }

  Future<void> showRecentShops(List<ShopModel> shops) async {
    final uid = favouriteAccountId;
    final shop = await showModalBottomSheet<ShopModel>(
      context: context, useSafeArea: true, showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheet) => SafeArea(child: ListView(
        shrinkWrap: true,
        children: [
          const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Recently viewed', style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text))),
          for (final item in shops)
            ListTile(
              leading: ClipRRect(borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(dimension: 42, child: ShopPhoto(shop: item))),
              title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(item.priceLabel),
              trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
              onTap: () => Navigator.pop(sheet, item),
            ),
        ],
      )),
    );
    if (mounted && uid == favouriteAccountId && shop != null) openShopDetails(shop);
  }

  Widget personalSections() {
    final history = _history;
    final past = history == null || history.isCached ? <CustomerAppointment>[] :
    appointmentsForTab(history.appointments, past: true, now: DateTime.now())
        .where((b) => b.canRepeat).toList();
    final upcoming = history == null || history.isCached ? <CustomerAppointment>[] :
    appointmentsForTab(history.appointments, past: false, now: DateTime.now());
    final byId = {for (final shop in publishedShops) shop.placeId: shop};
    final recent = _recentIds.map((id) => byId[id]).whereType<ShopModel>().take(10).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (upcoming.isNotEmpty)
        Card(
          elevation: 0, margin: const EdgeInsets.only(top: 4, bottom: 2),
          color: AppColors.selected,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.avatar)),
          child: ListTile(
            dense: true, visualDensity: VisualDensity.compact,
            minLeadingWidth: 20, horizontalTitleGap: 10,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            leading: const Icon(Icons.event_available, size: 19, color: AppColors.primary),
            title: Text('Next visit · ${upcoming.first.shopName}',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                    color: AppColors.primary)),
            subtitle: Text('${upcoming.first.dateLabel} · ${upcoming.first.timeLabel}',
                style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
            trailing: const Icon(Icons.chevron_right, size: 18, color: AppColors.primary),
            onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => CustomerAppointmentDetailsScreen(appointment: upcoming.first))),
          ),
        ),
      if (past.isNotEmpty) bookAgainRow(past.first),
      if (recent.isNotEmpty) ...[
        Row(children: [
          const Expanded(child: Padding(
            padding: EdgeInsets.only(top: 12, bottom: 7),
            child: Text('Recently viewed', style: TextStyle(
              color: AppColors.text, fontSize: 14, fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            )),
          )),
          if (recent.length > 3)
            TextButton(onPressed: () => showRecentShops(recent),
                child: const Text('See all', style: TextStyle(color: AppColors.primary))),
        ]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final shop in recent.take(3)) recentShopTile(shop),
          ]),
        ),
      ],
    ]);
  }

<<<<<<< HEAD
  // US49: Change only the sort order; keep other filters and search.
  void changeShopSort(ShopSort sort) {
    if (!mounted || filters.sort == sort) return;

    setState(() {
      filters = ShopFilters(
        sort: sort,
        serviceIds: List.of(filters.serviceIds),
        maxPrice: filters.maxPrice,
        favouritesOnly: filters.favouritesOnly,
        minimumRating: filters.minimumRating,
      );
    });
  }

  String shopSortLabel(ShopSort sort) {
    switch (sort) {
      case ShopSort.recommended:
        return 'Recommended';
      case ShopSort.lowestPrice:
        return 'Price: low to high';
      case ShopSort.highestPrice:
        return 'Price: high to low';
      case ShopSort.highestRated:
        return 'Highest rated';
      case ShopSort.mostReviewed:
        return 'Most reviewed';
      case ShopSort.nameAZ:
        return 'Name: A–Z';
      case ShopSort.nameZA:
        return 'Name: Z–A';
    }
  }

  Widget quickSortControl() {
    return PopupMenuButton<ShopSort>(
      initialValue: filters.sort,
      tooltip: 'Sort barber shops',
      onSelected: changeShopSort,
      itemBuilder: (context) => [
        for (final sort in [
          ShopSort.recommended,
          ShopSort.lowestPrice,
          ShopSort.highestPrice,
          ShopSort.highestRated,
          ShopSort.mostReviewed,
          ShopSort.nameAZ,
          ShopSort.nameZA,
        ])
          CheckedPopupMenuItem<ShopSort>(
            value: sort,
            checked: filters.sort == sort,
            child: Text(shopSortLabel(sort)),
          ),
      ],
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.sort_rounded,
              size: 20,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Sort by: ${shopSortLabel(filters.sort)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }


  bool get shopDataLoading =>
      initialLoading || context.read<ShopViewModel>().loading;

  bool get shopDataError {
    final vm = context.read<ShopViewModel>();
    return vm.error != null || !vm.loaded;
=======
  Widget bookAgainRow(CustomerAppointment visit) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: AppColors.selected,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.avatar),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => CustomerBookingScreen(
              previousBarberId: visit.barberId,
              previousServiceIds: visit.serviceIds,
            ),
          )),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(children: [
              const Icon(Icons.replay_rounded, size: 19, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Book again', style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary,
                  )),
                  const SizedBox(height: 2),
                  Text('${visit.shopName} · ${visit.serviceLabel}',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
                ],
              )),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_forward_rounded, size: 17, color: AppColors.primary),
            ]),
          ),
        ),
      ),
    );
>>>>>>> a2c6c2d9c99482acbc55b550912cab2467b1494d
  }

  Widget recentShopTile(ShopModel shop) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openShopDetails(shop),
          child: SizedBox(
            width: 172,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox.square(dimension: 36, child: ShopPhoto(shop: shop)),
                ),
                const SizedBox(width: 9),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shop.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                            color: AppColors.text)),
                    const SizedBox(height: 2),
                    Text(shop.priceLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: AppColors.primary)),
                  ],
                )),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  void changeShopSort(ShopSort sort) {
    if (filters.sort == sort) return;

    setState(() {
      filters = ShopFilters(
        sort: sort,
        serviceIds: filters.serviceIds,
        maxPrice: filters.maxPrice,
        favouritesOnly: filters.favouritesOnly,
        minimumRating: filters.minimumRating,
      );
    });
  }

  Widget sortChip(String label, ShopSort sort) {
    final active = filters.sort == sort;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: active,
        onSelected: (_) => changeShopSort(sort),
        showCheckmark: false,
        shape: const StadiumBorder(),
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary,
        side: BorderSide(color: active ? AppColors.primary : AppColors.border),
        labelPadding: const EdgeInsets.symmetric(horizontal: 10),
        padding: EdgeInsets.zero,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: active ? AppColors.surface : AppColors.primary,
        ),
      ),
    );
  }

  Widget quickFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        sortChip('Recommended', ShopSort.recommended),
        sortChip('Top rated', ShopSort.highestRated),
        sortChip('Most reviewed', ShopSort.mostReviewed),
        sortChip('Lowest price', ShopSort.lowestPrice),
      ]),
    );
  }

  // Keep the last successful shop list visible during a refresh.
  bool get shopDataLoading {
    final vm = context.read<ShopViewModel>();
    return initialLoading || (vm.loading && !vm.loaded);
  }

  bool get shopDataError => !context.read<ShopViewModel>().loaded;

  bool get discoverLoading => shopDataLoading || favouritesLoading ||
      (locating && currentLocation == null && !browseAll &&
          searchController.text.trim().isEmpty);

  // Use the saved list only after the first successful request.
  List<ShopModel> get publishedShops {
    final vm = context.read<ShopViewModel>();
    if (shopDataLoading || shopDataError) return [];
    final results = vm.shops.where(hasShopLocation).toList();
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
    // All shops are shown only if the customer explicitly chooses them or searches.
    if (location == null) {
      return browseAll || searchController.text.trim().isNotEmpty ? results : [];
    }
    if (!browseAll && searchController.text.trim().isEmpty) {
      results.removeWhere((shop) => shopDistanceKm(location, shop)! > nearbyRadiusKm);
    }
    results.sort((a, b) => shopDistanceKm(location, a)!
        .compareTo(shopDistanceKm(location, b)!));
    return results;
  }

  bool get onlySorting => filters.serviceIds.isEmpty && filters.maxPrice == null &&
      !filters.favouritesOnly && filters.minimumRating == null;

  List<ShopModel> get searchableShops => filters.apply(publishedShops, '', ratings: _ratings);

  List<ShopModel> get filteredShops => filters.apply(shops, searchController.text, ratings: _ratings);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _discoveryClock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      loadDiscover();
    });
  }

  // Start both requests together. The list can render as soon as shops and
  // a usable location arrive; it need not wait for a second GPS reading.
  Future<void> loadDiscover() async {
    final vm = context.read<ShopViewModel>();
    unawaited(locateCustomer());
    try {
      await vm.loadShops();
    } finally {
      if (mounted) setState(() => initialLoading = false);
    }
  }

  // Pulling down and tapping Discover share this server request.
  Future<void> refreshDiscover() async {
    final vm = context.read<ShopViewModel>();
    if (initialLoading || vm.loading || switchingWorkspace) return;
    await vm.loadShops();
  }

  void onCustomerTabTap(int index) {
    if (context.read<UserViewModel>().loading || switchingWorkspace) return;
    changeTab(index);
    if (index != 0 || initialLoading || context.read<ShopViewModel>().loading) return;

    // Let the Discover tab become visible before showing its refresh spinner.
    final uid = favouriteAccountId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || selectedIndex != 0 || showFavourites ||
          switchingWorkspace || favouriteAccountId != uid) return;
      discoverRefreshKey.currentState?.show();
    });
  }

  // Returning from Android location settings should retry automatically.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted &&
        !locating && (currentLocation == null || usingLastKnownLocation)) {
      unawaited(locateCustomer());
    }
  }

  // Load a separate saved list when the signed-in customer changes.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = Provider.of<UserViewModel>(context);
    final userId = user.users == null ? null : user.userId;
    if (userId == favouriteAccountId) return;

    // Start each account on Nearby without the previous customer's search.
    searchController.clear();
    browseAll = false;

    unawaited(_historySubscription?.cancel());
    _history = null;
    clearRatingListeners();
    filters = const ShopFilters();
    _recentIds.clear();
    _readNotices.clear();
    _noticeReadReady = false;
    favouriteAccountId = userId;
    if (userId != null) {
      watchHistory(userId);
      unawaited(loadPersonalData(userId));
    }
    selectedIndex = 0;
    visitedTabs.clear();
    visitedTabs.add(0);
    initialMapSearch = null;
    mapSearchVersion = 0;
    favouriteIds.clear();
    favouritesReady = false;
    showFavourites = false;
    favouritesLoading = userId != null;
    if (userId != null) loadFavourites(userId);
  }

  Future<void> loadFavourites(String userId) async {
    try {
      // Finish any pending save before reading the saved list again.
      await favouriteWrites;
      final saved = await AppPreferences.getFavourites(userId);
      if (!mounted || favouriteAccountId != userId) return;
      setState(() {
        favouritesReady = true;
        favouriteIds.addAll(saved);
        favouritesLoading = false;
      });
    } catch (_) {
      if (!mounted || favouriteAccountId != userId) return;
      setState(() => favouritesLoading = false);
      showMessage('Favourites could not be loaded. New favourites will only '
          'be available during this session.');
    }
  }

  // Reuse only a recent device reading, and only with location permission.
  // This is not saved in Firebase or in our own local preferences.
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
    if (!mounted || locating) return currentLocation;
    setState(() {
      locating = true;
      locationMessage = null;
      areaLabel = null;
      currentLocation = null;
      usingLastKnownLocation = false;
    });
    try {
      final recent = await recentDeviceLocation();
      if (!mounted) return null;
      if (recent != null) {
        setState(() {
          currentLocation = recent;
          usingLastKnownLocation = true;
        });
      }

      LatLng location;
      try {
        location = await requestCustomerLocation();
      } on TimeoutException {
        // On a cold emulator boot, GPS may not be ready on the first attempt.
        // Retry once if we still have no position. Never retry permission errors.
        if (!mounted) return null;
        if (currentLocation != null) rethrow;
        location = await requestCustomerLocation();
      }
      if (!mounted) return null;
      setState(() {
        currentLocation = location;
        usingLastKnownLocation = false;
      });
      return location;
    } catch (error) {
      if (!mounted) return null;
      setState(() {
        // Retain the recent reading only for a GPS timeout, not denied access.
        if (error is! TimeoutException || !usingLastKnownLocation) {
          currentLocation = null;
          usingLastKnownLocation = false;
        }
        locationMessage = currentLocation != null
            ? 'Could not refresh GPS. Using your last known location.'
            : error is StateError
            ? error.message.toString()
            : 'Could not get your location. Tap refresh or check GPS.';
      });
      return currentLocation;
    } finally {
      if (mounted) setState(() => locating = false);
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

  // Search every registered shop, even outside the default nearby radius.
  Future<void> openDiscoverSearch() async {
    if (discoverLoading) return;
    final uid = favouriteAccountId;
    final result = await openCustomerSearch(context,
        shops: searchableShops, initialQuery: searchController.text);
    if (!mounted || uid != favouriteAccountId || result == null) return;
    if (result.place != null) {
      setState(() {
        searchController.clear();
        initialMapSearch = result;
        // The map reads initialSearch when it is created. Reset it only
        // for an explicit new place search, not for ordinary tab switches.
        mapSearchVersion++;
        visitedTabs.add(1);
        selectedIndex = 1;
        showFavourites = false;
      });
    } else if (result.shop != null) {
      // Use the exact registered shop instead of an external place listing.
      openShopDetails(result.shop!);
    } else {
      setState(() {
        searchController.text = result.query;
        if (result.query.isEmpty) browseAll = true;
      });
    }
  }

  // Shop Filters
  Future<void> openFilters() async {
    if (discoverLoading) return;
    final uid = favouriteAccountId;
    FocusScope.of(context).unfocus();

    final result = await showModalBottomSheet<ShopFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShopFilterSheet(
        shops: shops,
        searchQuery: searchController.text,
        initialFilters: filters,
      ),
    );

    if (!mounted || uid != favouriteAccountId || result == null) return;
    setState(() => filters = result);
  }

  void clearFilters() {
    setState(() => filters = const ShopFilters());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _discoveryClock?.cancel();
    unawaited(_historySubscription?.cancel());
    clearRatingListeners();
    searchController.dispose();
    super.dispose();
  }

  // Show Message
  void showMessage(String message, {
    String title = 'KapalTime',
    MessageType type = MessageType.info,
  }) {
    AppMessage.show(context, title: title, message: message, type: type);
  }

  // Reuse the original workspace sheet with real Firebase sign-in.
  Future<void> openWorkspaceSwitcher() async {
    final vm = context.read<UserViewModel>();
    final shops = context.read<ShopViewModel>();
    final reviews = context.read<RegistrationReviewViewModel>();
    final navigator = Navigator.of(context);
    if (vm.loading || switchingWorkspace) return;
    FocusScope.of(context).unfocus();

    String? signedInRole;
    bool signedOut = false;

    await WorkspaceSignInSheet.show(
      context,
      initialRole: 'Customer',
      onSignIn: (role, email, password) async {
        if (!mounted || vm.loading) return 'Please try again shortly.';

        // Complete pending favourite writes before leaving the old account.
        if (!signedOut) {
          try {
            await WorkspaceCheck.verify(email, password, role.toLowerCase());
          } catch (error) {
            if (error.toString().contains('email-not-verified')) {
              return 'Verify the new email before switching. Your current account is still active.';
            }
            return AppMessage.friendlyError(error.toString(),
                fallback: 'Could not verify this workspace. Your current account is still active.');
          }
          if (!mounted) return 'Please reopen the workspace switcher.';
          await favouriteWrites;
          if (!mounted || vm.loading) return 'Please try again shortly.';
          if (shops.loading || shops.saving || reviews.loading) {
            return 'Account data is still loading. Please try again shortly.';
          }

          // Cover the old profile while the accounts are changing.
          setState(() => switchingWorkspace = true);
          if (!await vm.signOut()) {
            if (mounted) setState(() => switchingWorkspace = false);
            return AppMessage.friendlyError(vm.error,
                fallback: 'Could not sign out. Please try again.');
          }
          signedOut = true;
          shops.clear();
          reviews.clear();
        }

        // The same ViewModel enforces verification, roles and approval.
        final targetRole = role.toLowerCase();
        final success = targetRole == 'admin'
            ? await vm.adminLogin(email, password)
            : await vm.login(email, password, role: targetRole);
        if (!success) {
          if ((vm.error ?? '').contains('email-not-verified')) {
            return 'Verify your email, then retry or return to Login.';
          }
          return 'The previous session ended. Retry or close to log in. '
              '${AppMessage.friendlyError(vm.error)}';
        }

        signedInRole = targetRole;
        return null;
      },
    );

    if (!mounted || !navigator.mounted || !signedOut) return;

    // Closing after a failed login must not reopen a signed-out profile.
    Widget home = const LoginScreen();
    Future<void> logout() async {
      if (await vm.signOut() && navigator.mounted) {
        shops.clear();
        reviews.clear();
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
        );
      }
    }

    if (signedInRole == 'customer') {
      home = const CustomerDiscoverScreen();
    } else if (signedInRole == 'barber') {
      home = BarberHomeScreen(onLogout: logout);
    } else if (signedInRole == 'admin') {
      home = AdminReviewRegistrationsScreen(onLogout: logout);
    }

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => home),
          (route) => false,
    );
  }

  // Profile Navigation
  void openEditProfile() {
    if (context.read<UserViewModel>().loading) return;
    setState(() => isEditingProfile = true);
  }

  void closeEditProfile() {
    if (isSavingProfile || context.read<UserViewModel>().loading) return;
    FocusScope.of(context).unfocus();
    setState(() => isEditingProfile = false);
  }

  Future<String?> askCurrentPassword() {
    String password = '';
    final formKey = GlobalKey<FormState>();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Confirm your password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Enter your current password to change your email address.'),
              const SizedBox(height: 16),
              TextFormField(
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.visiblePassword,
                onChanged: (value) => password = value,
                validator: AppValidators.currentPassword,
                decoration: InputDecoration(
                  labelText: 'Current password',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary,
                foregroundColor: Colors.white),
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, password);
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  // Save Profile
  Future<void> saveProfile(UserModel edited) async {
    final userViewModel = context.read<UserViewModel>();
    final user = userViewModel.users;
    if (user == null || userViewModel.loading || isSavingProfile) return;
    final photo = edited.profilePhoto;
    if (photo != null && photo.lengthInBytes > 384 * 1024) {
      showMessage('Please choose a smaller profile photo.',
          title: 'Photo too large', type: MessageType.error);
      return;
    }

    setState(() => isSavingProfile = true);
    bool emailChangeRequested = false;
    try {
      if (edited.email.toLowerCase() != user.email.toLowerCase()) {
        final password = await askCurrentPassword();
        if (!mounted || password == null) return;
        final success = await userViewModel.requestEmailChange(
          user.id, edited.email, password,
        );
        if (!mounted) return;
        if (!success) {
          showMessage(AppMessage.friendlyError(userViewModel.error, currentPassword: true),
              title: 'Unable to change email', type: MessageType.error);
          return;
        }
        emailChangeRequested = true;
      }
      // Keep the current email until the new one is verified.
      final model = UserModel(
        id: user.id,
        firstName: edited.firstName,
        lastName: edited.lastName,
        contact: edited.contact,
        email: user.email,
        address: edited.address,
        profilePhoto: photo,
        appointmentReminders: user.appointmentReminders,
        bookingChanges: user.bookingChanges,
        // Keep the saved account role and shop details.
        role: user.role,
        shopName: user.shopName,
      );
      final success = await userViewModel.editProfile(user.id, model);
      if (!mounted) return;
      if (success) {
        setState(() {
          selectedIndex = 3;
          isEditingProfile = false;
        });
        showMessage(emailChangeRequested
            ? 'Profile saved. Verify your new email, then sign in again.'
            : 'Your changes have been saved.',
            title: 'Profile updated', type: MessageType.success);
      } else {
        final error = AppMessage.friendlyError(userViewModel.error);
        showMessage(emailChangeRequested
            ? '$error Email verification was requested separately.' : error,
            title: 'Unable to save profile', type: MessageType.error);
      }
    } finally {
      if (mounted) setState(() => isSavingProfile = false);
    }
  }

  // Notification Actions
  Future<void> updatePreferences({bool? reminders, bool? changes}) async {
    final userViewModel = context.read<UserViewModel>();
    final user = userViewModel.users;
    if (user == null || userViewModel.loading || isSavingProfile) return;

    final model = UserModel(
      id: user.id,
      firstName: user.firstName,
      lastName: user.lastName,
      contact: user.contact,
      email: user.email,
      address: user.address,
      profilePhoto: user.profilePhoto,
      appointmentReminders: reminders ?? user.appointmentReminders,
      bookingChanges: changes ?? user.bookingChanges,
      role: user.role,
      shopName: user.shopName,
    );
    final success = await userViewModel.editProfile(user.id, model);
    if (!mounted) return;
    if (!success) showMessage(AppMessage.friendlyError(userViewModel.error),
        title: 'Unable to save preferences', type: MessageType.error);
  }

  void updateAppointmentReminders(bool value) {
    updatePreferences(reminders: value);
  }

  void updateBookingChanges(bool value) {
    updatePreferences(changes: value);
  }

  // Update both lists immediately and save the selected shop IDs.
  void toggleFavourite(ShopModel shop, {VoidCallback? onUndo}) {
    final userId = favouriteAccountId;
    if (userId == null || favouritesLoading) return;

    setState(() {
      if (favouriteIds.contains(shop.placeId)) {
        favouriteIds.remove(shop.placeId);
      } else {
        favouriteIds.add(shop.placeId);
      }
      shop.isFavourite = favouriteIds.contains(shop.placeId);
    });

    // Give feedback using the app's existing message style.
    final added = favouriteIds.contains(shop.placeId);
    if (added) {
      showMessage(favouritesReady ? '${shop.name} is now in your favourites.'
          : 'Saved for this session only.',
          title: 'Added to favourites', type: MessageType.success);
    } else {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.surface,
          content: Text('Removed ${shop.name} from favourites',
              style: const TextStyle(color: AppColors.danger)),
          action: SnackBarAction(
            label: 'Undo', textColor: AppColors.primary,
            onPressed: () {
              if (!mounted || favouriteAccountId != userId ||
                  favouriteIds.contains(shop.placeId)) return;
              toggleFavourite(shop);
              onUndo?.call();
            },
          ),
        ));
    }

    if (!favouritesReady) return;
    final saved = favouriteIds.toList();

    // Save in tap order so quick taps cannot overwrite newer choices.
    favouriteWrites = favouriteWrites.then((_) async {
      try {
        await AppPreferences.saveFavourites(userId, saved);
      } catch (_) {
        if (mounted && favouriteAccountId == userId) {
          showMessage('Your favourites changed for this session, but could '
              'not be saved on this device.');
        }
      }
    });
  }

  // Open favourites inside Discover, keeping the bottom navbar visible.
  void openFavourites() {
    FocusScope.of(context).unfocus();
    setState(() => showFavourites = true);
    refreshFavouriteShops();
  }

  void closeFavourites() {
    setState(() => showFavourites = false);
  }

  Future<void> refreshFavouriteShops() async {
    await context.read<ShopViewModel>().loadShops();
  }

  // Shop Details
  void openShopDetails(ShopModel shop) {
    if (favouritesLoading) return;
    shop.isFavourite = favouriteIds.contains(shop.placeId);
    rememberShop(shop);
    FocusScope.of(context).unfocus();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (details, redraw) => BarberDetailsScreen(
            shop: shop,
            onFavouriteTap: () => toggleFavourite(shop, onUndo: () {
              if (details.mounted) redraw(() {});
            }),
          ),
        ),
      ),
    );
  }

  // Start a booking with the exact shop selected on the map.
  void openMapBooking(ShopModel shop) {
    rememberShop(shop);
    FocusScope.of(context).unfocus();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerBookingScreen(
          shop: shop,
          isDemo: false,
        ),
      ),
    );
  }

  // Bottom Navigation
  void changeTab(int index) {
    if (context.read<UserViewModel>().loading) return;
    FocusScope.of(context).unfocus();

    setState(() {
      visitedTabs.add(index);
      selectedIndex = index;
      if (index != 1) initialMapSearch = null;
      showFavourites = false;
    });
  }

  // Keep each tab's original header and safe area, even when it is hidden.
  Widget tabPage(Widget page, {required int index, required bool active,
    bool isMap = false,
    bool editing = false}) {
    return TickerMode(
      key: ValueKey(index),
      enabled: active,
      child: ExcludeFocus(
        excluding: !active,
        // Hidden scroll views must not share the route's primary controller.
        child: PrimaryScrollController.none(
          child: SafeArea(
            top: !isMap,
            bottom: editing,
            child: Column(
              children: [
                if (!isMap) const CustomAppBar(),
                Expanded(child: page),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Main UI
  @override
  Widget build(BuildContext context) {
    final userViewModel = context.watch<UserViewModel>();
    context.watch<ShopViewModel>(); // rebuild when published shops load
    scheduleRatingSync();
    if (switchingWorkspace) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: SizedBox.expand(),
      );
    }
    final user = userViewModel.users;
    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: userViewModel.loading
              ? const CircularProgressIndicator()
              : TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final success = await userViewModel.signOut();
              if (!mounted) return;
              if (success) {
                navigator.pushAndRemoveUntil(MaterialPageRoute(
                    builder: (_) => const LoginScreen()), (route) => false);
              } else {
                showMessage(AppMessage.friendlyError(userViewModel.error),
                    title: 'Unable to sign out', type: MessageType.error);
              }
            },
            child: const Text('Return to sign in'),
          ),
        ),
      );
    }

    final isFavouritesPage = selectedIndex == 0 && showFavourites;
    // Favourites and Edit Profile are temporary pages, separate from the
    // four main tabs, so opening them does not discard the main pages.
    final activePage = isEditingProfile ? 5 : (isFavouritesPage ? 4 : selectedIndex);

    final pages = <Widget>[
      // Discover
      Builder(builder: discoverPage),
      // Map uses the same shop data as Discover.
      CustomerMapScreen(
        key: ValueKey(mapSearchVersion),
        // Keep all published locations on the map for panning and searching.
        shops: searchableShops,
        initialSearch: initialMapSearch,
        isDemo: false,
        currentLocation: currentLocation,
        locating: locating,
        locationMessage: locationMessage,
        onLocate: locateCustomer,
        onLocationSettings: openLocationSettings,
        shopsLoading: shopDataLoading,
        shopsError: shopDataError,
        onRefreshShops: () => context.read<ShopViewModel>().loadShops(),
        onBack: () => changeTab(0),
        onBook: openMapBooking,
      ),
      // Customer appointments use the existing bottom navigation.
      CustomerAppointmentsScreen(
        onDiscover: () => changeTab(0),
        onNewBooking: () {
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => const CustomerBookingScreen(),
          ));
        },
      ),
      // Customer Profile
      CustomerProfileScreen(
        user: user,
        onEditProfile: openEditProfile,
        onRemindersChanged: updateAppointmentReminders,
        onBookingChangesChanged: updateBookingChanges,
        onSwitchWorkspace: openWorkspaceSwitcher,
      ),
      // Mount temporary pages only while they are open.
      if (isFavouritesPage)
        CustomerFavouritesScreen(
          shops: favouriteShops,
          savedCount: favouriteIds.length,
          loading: favouritesLoading || shopDataLoading,
          error: shopDataError,
          onBack: closeFavourites,
          onRefresh: refreshFavouriteShops,
          onShopTap: openShopDetails,
          onFavouriteTap: toggleFavourite,
          distanceLabel: (shop) => shopDistanceLabel(currentLocation, shop),
        )
      else
        const SizedBox.shrink(),
      if (isEditingProfile)
        EditProfileScreen(
          key: editProfileKey,
          user: user,
          onBack: closeEditProfile,
          saving: isSavingProfile,
          onSave: saveProfile,
        )
      else
        const SizedBox.shrink(),
    ];

    return PopScope(
      canPop: !isEditingProfile && !isFavouritesPage && !userViewModel.loading,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || userViewModel.loading) return;
        if (isEditingProfile && !isSavingProfile) {
          editProfileKey.currentState?.confirmBack();
        } else if (isFavouritesPage && !isEditingProfile) {
          closeFavourites();
        }
      },
      child: Scaffold(
        // Allows content to appear behind the glass navbar
        extendBody: !isEditingProfile,
        resizeToAvoidBottomInset: true,
        backgroundColor:
        isEditingProfile || selectedIndex != 1
            ? AppColors.background
            : AppColors.surface,
        // Hide bottom navbar on Edit Profile
        bottomNavigationBar: isEditingProfile || MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : CustomBottomNav(
          currentIndex: selectedIndex,
          onTap: onCustomerTabTap,
        ),
        body: KeyedSubtree(
          // Never reuse a customer's tab state for a different account.
          key: ValueKey(user.id),
          child: IndexedStack(
            index: activePage,
            sizing: StackFit.expand,
            children: [
              for (var index = 0; index < pages.length; index++)
                if (index < 4 ? visitedTabs.contains(index) : index == activePage)
                  tabPage(
                    pages[index],
                    index: index,
                    active: index == activePage,
                    isMap: index == 1,
                    editing: index == 5,
                  )
                else
                  SizedBox.shrink(key: ValueKey(index)),
            ],
          ),
        ),
      ),
    );
  }

  // Discover Page
  Widget discoverPage(BuildContext context) {
    return RefreshIndicator(
      key: discoverRefreshKey,
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: refreshDiscover,
      child: discoverContent(context),
    );
  }

  Widget discoverContent(BuildContext context) {
    final vm = context.read<ShopViewModel>();
    final loading = discoverLoading;
    final error = shopDataError;
    final results = loading || error ? <ShopModel>[] : filteredShops;
    final ratingIds = filters.needsRatings && !loading && !error
        ? shops.where((shop) => shop.acceptingClients).map((shop) => shop.placeId).toList()
        : const <String>[];
    final waiting = ratingIds.any((id) =>
    !_ratings.containsKey(id) && !_ratingErrors.contains(id));
    final cached = ratingIds.any((id) => _ratings[id]?.isCached == true);
    final failed = ratingIds.any(_ratingErrors.contains);
    final bottomPadding =
        MediaQuery.paddingOf(context).bottom;

    return Container(
      // A soft tint behind the white controls, using the existing palette.
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.selected, AppColors.background, AppColors.background],
          stops: [0, 0.48, 1],
        ),
      ),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          18,
          12,
          18,
          20 + bottomPadding,
        ),
        keyboardDismissBehavior:
        ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Keep the heading, favourites and notifications on the same row.
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DISCOVER', style: TextStyle(
                        color: AppColors.primary, fontSize: 10,
                        fontWeight: FontWeight.w600, letterSpacing: 1.5,
                      )),
                      SizedBox(height: 5),
                      Text('Find your next cut.', style: TextStyle(
                        color: AppColors.text, fontSize: 25,
                        fontWeight: FontWeight.w700, letterSpacing: -1,
                        height: 1.16,
                      )),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                circleButton(
                  Icons.favorite_border_rounded,
                  openFavourites,
                  tooltip: 'Favourites',
                ),
                const SizedBox(width: 6),
                circleButton(
                  Icons.notifications_none_rounded,
                  _noticeReadReady ? openNotifications : null,
                  tooltip: 'Notifications',
                  showBadge: _noticeReadReady && notices.any((n) => !_readNotices.contains(n.id)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Search and filters are now closer to the heading.
            searchRow(),
            if (vm.loaded && !vm.loading && vm.error != null)
              Row(children: [
                const Expanded(
                  child: Text(
                    'Could not refresh. Showing the last available shops.',
                    style: TextStyle(fontSize: 12, color: AppColors.secondary),
                  ),
                ),
                TextButton(onPressed: refreshDiscover, child: const Text('Retry')),
              ]),
            const SizedBox(height: 10),
            locationPanel(),
            if (!loading && !error) ...[
<<<<<<< HEAD
              quickSortControl(),
              if (searchController.text.trim().isEmpty && filters.activeCount == 0) personalSections(),
              if (filters.needsRatings && shops.any((s) => s.acceptingClients && !_ratings.containsKey(s.placeId) && !_ratingErrors.contains(s.placeId)))
                const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Checking verified ratings… Connect to confirm results.', style: TextStyle(color: AppColors.secondary, fontSize: 12))),
              if (filters.needsRatings && _ratingErrors.isNotEmpty)
                TextButton(onPressed: () => setState(clearRatingListeners), child: const Text('Some ratings unavailable. Retry')),
=======
              const SizedBox(height: 3),
              quickFilters(),
              if (searchController.text.trim().isEmpty && onlySorting) personalSections(),
              if (waiting)
                const Text('Checking ratings…'),
              if (cached)
                const Text('Showing saved ratings. Results may be incomplete offline.',
                    style: TextStyle(color: AppColors.secondary, fontSize: 12)),
              if (failed || cached)
                TextButton(
                  onPressed: () => setState(clearRatingListeners),
                  child: Text(failed ? 'Some ratings unavailable. Retry' : 'Refresh ratings'),
                ),
>>>>>>> a2c6c2d9c99482acbc55b550912cab2467b1494d
            ],
            const SizedBox(height: 10),
            // Nearby shops heading
            Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    searchController.text.trim().isNotEmpty ? 'Search results' :
                    !browseAll ? 'Nearby shops' : 'Available shops',
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    final text = searchController.text.trim();
                    initialMapSearch = text.isEmpty ? null : MapSearchResult(query: text);
                    mapSearchVersion++;
                    changeTab(1);
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    backgroundColor: AppColors.selected,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                  ),
                  icon: const Icon(
                    Icons.map_outlined,
                    size: 18,
                  ),
                  label: const Text('Map'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (!loading && !error && (filters.activeCount > 0 ||
                searchController.text.trim().isNotEmpty)) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${results.length} ${results.length == 1 ? 'shop' : 'shops'} found',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                  if (filters.activeCount > 0)
                    TextButton(
                      onPressed: clearFilters,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                      ),
                      child: const Text('Clear filters'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            // Shops
            if (loading)
              const LoadingShimmer()
            else if (error)
              Center(child: Column(children: [
                const Text('Could not load shops. Please try again.'),
                TextButton(onPressed: () => context.read<ShopViewModel>().loadShops(),
                    child: const Text('Retry')),
              ]))
            else if (results.isEmpty && waiting)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (results.isEmpty && (failed || cached))
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Reconnect to check all shops or clear the rating filter.'),
                  )
                else
                  shopList(results),
          ],
        ),
      ),
    );
  }

  // Keep location controls compact without hiding GPS errors or settings.
  String? areaLabel;
  bool lookingUpArea = false;

  Future<void> showAreaName() async {
    final point = currentLocation;
    if (point == null || lookingUpArea) return;
    final lookup = CustomerPlaceSearch();
    if (!lookup.usesGeoapify) {
      lookup.dispose();
      showMessage('An area lookup key is required. Nearby shops still work.');
      return;
    }
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Show your area?'),
        content: const Text('Send your approximate coordinates to Geoapify once to find the area name.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Show area')),
        ],
      ),
    );
    if (!mounted || accepted != true || point != currentLocation) {
      lookup.dispose();
      return;
    }
    setState(() => lookingUpArea = true);
    try {
      final label = await lookup.areaName(point);
      if (!mounted || point != currentLocation) return;
      if (label == null) {
        showMessage('Area name unavailable. Try again later.');
      } else {
        setState(() => areaLabel = label);
      }
    } catch (_) {
      if (mounted) showMessage('Could not look up your area. Check your connection.');
    } finally {
      lookup.dispose();
      if (mounted) setState(() => lookingUpArea = false);
    }
  }

  Widget locationPanel() {
    final hasLocation = currentLocation != null;
    final findingLocation = !hasLocation && (locating ||
        (initialLoading && locationMessage == null));
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.my_location_rounded,
                  color: AppColors.primary, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      findingLocation ? 'Finding location…'
                          : usingLastKnownLocation ? 'Last known location'
                          : hasLocation ? (areaLabel ?? 'Current location') : 'Location unavailable',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (hasLocation || browseAll || searchController.text.trim().isNotEmpty)
                      Text(
                        searchController.text.trim().isNotEmpty ? 'Searching all published shops'
                            : browseAll ? 'All published shops'
                            : 'Within ${nearbyRadiusKm.toInt()} km${locating ? ' · Updating…' : ''}',
                        style: const TextStyle(
                          fontSize: 11, color: AppColors.secondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (hasLocation && !locating && !usingLastKnownLocation && areaLabel == null)
                TextButton(
                  onPressed: lookingUpArea ? null : showAreaName,
                  child: Text(lookingUpArea ? 'Finding…' : 'Show area',
                      style: const TextStyle(fontSize: 12, color: AppColors.primary)),
                ),
              if (locating || findingLocation)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else
                IconButton(
                  tooltip: 'Refresh location',
                  onPressed: locateCustomer,
                  icon: const Icon(Icons.refresh_rounded,
                      color: AppColors.primary, size: 19),
                ),
            ],
          ),
          if (searchController.text.trim().isEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 6),
              child: Row(children: [
                for (final all in [false, true])
                  Expanded(child: Semantics(
                    selected: browseAll == all,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: browseAll == all ? AppColors.selected : AppColors.surface,
                        foregroundColor: browseAll == all ? AppColors.primary : AppColors.secondary,
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => setState(() => browseAll = all),
                      child: Text(all ? 'All shops' : 'Nearby · 10 km',
                          textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                    ),
                  )),
              ]),
            ),
          if (!locating && !findingLocation && locationMessage != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, right: 8),
              child: Text(locationMessage!, style: const TextStyle(
                  fontSize: 12, color: AppColors.secondary)),
            ),
            if (!hasLocation)
              TextButton(
                onPressed: openLocationSettings,
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: const Text('Location settings'),
              ),
          ],
        ],
      ),
    );
  }

  // Search and filter use matching white surfaces and subtle borders.
  Widget searchRow() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: searchController,
            readOnly: true,
            showCursor: false,
            onTap: discoverLoading ? null : openDiscoverSearch,
            style: const TextStyle(fontSize: 14, color: AppColors.text),
            decoration: InputDecoration(
              hintText: 'Shop or area',
              suffixIcon: searchController.text.isEmpty ? null : IconButton(
                tooltip: 'Clear search',
                onPressed: () => setState(searchController.clear),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
              hintStyle: const TextStyle(fontSize: 14, color: AppColors.secondary),
              prefixIcon: const Icon(Icons.search_rounded,
                  size: 20, color: AppColors.secondary),
              prefixIconConstraints: const BoxConstraints(minWidth: 42, minHeight: 48),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              filled: true,
              fillColor: AppColors.surface.withValues(alpha: 0.94),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        filterButton(),
      ],
    );
  }

  // Compact glass button, matching the face scan and bottom navigation.
  Widget filterButton() {
    final active = filters.activeCount > 0;
    final radius = BorderRadius.circular(18);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.surface, active ? AppColors.avatar : AppColors.selected],
            ),
            border: Border.all(color: active
                ? AppColors.primary.withValues(alpha: 0.45) : AppColors.border),
            boxShadow: [BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 3),
            )],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              tooltip: 'Filters',
              onPressed: discoverLoading || shopDataError ? null : openFilters,
              icon: const Icon(Icons.tune_rounded, size: 19),
              color: AppColors.primary,
              disabledColor: AppColors.disabled,
            ),
          ),
        ),
        if (active)
          Positioned(
            right: -3,
            top: -3,
            child: IgnorePointer(child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white),
              ),
              child: Text('${filters.activeCount}', style: const TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white)),
            )),
          ),
      ],
    );
  }

  // Shared small header button.
  Widget circleButton(
      IconData icon,
      VoidCallback? onTap, {
        required String tooltip,
        bool showBadge = false,
        bool active = false,
      }) {
    final highlighted = active;
    return Stack(
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: Material(
            color: highlighted ? AppColors.selected : AppColors.surface.withValues(alpha: 0.88),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: highlighted
                  ? AppColors.primary : AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              tooltip: tooltip,
              onPressed: onTap,
              icon: Icon(icon, size: 21,
                  color: highlighted ? AppColors.primary : AppColors.text),
            ),
          ),
        ),
        if (showBadge)
          const Positioned(
            top: 10,
            right: 11,
            child: IgnorePointer(child: CircleAvatar(
                radius: 3.5, backgroundColor: AppColors.danger)),
          ),
      ],
    );
  }

  // Shop List
  Widget shopList(List<ShopModel> filtered) {
    // Do not label all shops as nearby when the device has no GPS reading.
    if (currentLocation == null && !browseAll &&
        searchController.text.trim().isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Center(
          child: Column(
            children: [
              const CircleAvatar(radius: 24, backgroundColor: AppColors.selected,
                  child: Icon(Icons.location_off_outlined, size: 24, color: AppColors.primary)),
              const SizedBox(height: 12),
              const Text('Location needed for nearby shops',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600,
                      color: AppColors.text)),
              const SizedBox(height: 6),
              const Text('Allow location and try again to find shops within 10 km.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.secondary)),
              TextButton(onPressed: locateCustomer,
                  child: const Text('Retry location')),
              TextButton(onPressed: () => setState(() => browseAll = true),
                  child: const Text('Show all shops')),
            ],
          ),
        ),
      );
    }
    if (filtered.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        child: Center(
          child: Column(
            children: [
              const CircleAvatar(radius: 24, backgroundColor: AppColors.selected,
                  child: Icon(Icons.search_off, size: 24, color: AppColors.primary)),
              const SizedBox(height: 12),
              const Text(
                'No shops found',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                publishedShops.isEmpty
                    ? 'No barber shops have published a location yet.'
                    : shops.isEmpty && currentLocation != null && !browseAll
                    ? 'No published shops within ${nearbyRadiusKm.toInt()} km of you.'
                    : 'Try a different search or change your filters.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.secondary),
              ),
              if (publishedShops.isNotEmpty && shops.isEmpty && !browseAll && currentLocation != null)
                TextButton(onPressed: () => setState(() => browseAll = true),
                    child: const Text('Show all shops')),
              TextButton(onPressed: () => context.read<ShopViewModel>().loadShops(),
                  child: const Text('Refresh shops')),
              if (filters.activeCount > 0 || searchController.text.trim().isNotEmpty)
                TextButton(
                  onPressed: () {
                    setState(() {
                      searchController.clear();
                      filters = const ShopFilters();
                    });
                  },
                  style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                  child: const Text('Clear search and filters'),
                ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final shop in filtered)
          ShopCard(
            key: ValueKey(shop.placeId),
            shop: shop,
            distanceLabel: shopDistanceLabel(currentLocation, shop),
            onTap: () {
              openShopDetails(shop);
            },
            onFavouriteTap: () {
              toggleFavourite(shop);
            },
          ),
      ],
    );
  }
}
