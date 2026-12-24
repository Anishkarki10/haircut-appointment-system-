// Main customer tabs, shop search and profile navigation.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:provider/provider.dart';

import '../../model/shared/user_model.dart';
import '../../model/shared/appointment.dart';
import '../../repo/customer/customer_appointments_repo.dart';
import '../../repo/shared/review_repo.dart';
import 'customer_notifications_screen.dart';
import 'customer_appointment_details_screen.dart';
import '../../viewmodel/shared/shop_view_model.dart';
import '../../viewmodel/shared/user_view_model.dart';
import '../../viewmodel/registration_review_view_model.dart';

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/service_catalog.dart' show serviceCatalog, formatRupees;
import '../../utils/shared/app_validators.dart';
import '../../widgets/shared/app_message.dart';
import '../../utils/customer/customer_location.dart';
import '../../utils/customer/customer_place_search.dart';
import '../../repo/customer/customer_workspace_check.dart';
import '../../utils/shared/app_preferences.dart';

import '../../widgets/customer/customer_custom_appbar.dart';
import '../../widgets/customer/customer_custom_bottom_navbar.dart';
import '../../widgets/shared/review_widgets.dart';
import '../../widgets/shared/shop_photo.dart';
import '../../widgets/customer/customer_loading_shimmer.dart';
import '../../model/shared/shop_model.dart';
import '../../widgets/customer/customer_service_sheet.dart';
import '../../widgets/customer/customer_shop_filter_sheet.dart';
import '../../widgets/customer/customer_map_search_sheet.dart';
import '../../widgets/customer/customer_location_picker.dart';
import '../../widgets/customer/customer_workplace_signin_sheet.dart';

import 'customer_edit_profile_screen.dart';
import 'customer_profile_screen.dart';
import 'customer_favourites_screen.dart';
import 'customer_map_screen.dart';
import 'customer_booking_screen.dart';
import 'customer_appointments_screen.dart';
import '../authentication/login_screen.dart';
import '../barber_home_screen.dart';
import '../admin_home_screen.dart';
import 'customer_barber_details_screen.dart';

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

  // Keep the browsing pin separate from the GPS origin used for directions.
  LatLng? _deviceLocation;
  CustomerPlace? _pin;
  LatLng? get currentLocation => _pin?.point ?? _deviceLocation;
  bool locating = false;
  bool usingLastKnownLocation = false;
  // Start loading before the first frame, not after it.
  bool initialLoading = true;
  bool browseAll = false;
  double _radius = nearbyRadiusKm;
  int _radiusVersion = 0;
  bool get _showPicks => searchController.text.trim().isEmpty && onlySorting;
  bool get _all => browseAll || currentLocation == null || searchController.text.trim().isNotEmpty;
  String get _km => '${_radius == _radius.roundToDouble() ? _radius.toInt() : _radius} km';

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

  // Load extra review data for filters and recommendations. Cards
  // share these subscriptions through CustomerReviewRepo.
  void scheduleRatingSync() {
    if (_ratingSyncScheduled) return;
    _ratingSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ratingSyncScheduled = false;
      if (!mounted) return;
      final uid = favouriteAccountId;
      final wanted = (filters.needsRatings || _showPicks) && uid != null
          ? (filters.needsRatings ? publishedShops : shops).where((s) => s.acceptingClients).map((s) => s.placeId).toSet()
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
    final byId = {for (final shop in publishedShops) shop.placeId: shop};
    final past = history == null || history.isCached ? <CustomerAppointment>[] :
    appointmentsForTab(history.appointments, past: true, now: DateTime.now())
        .where((b) => b.canRepeat && byId[b.barberId]?.acceptingClients == true).toList();
    final upcoming = history == null || history.isCached ? <CustomerAppointment>[] :
    appointmentsForTab(history.appointments, past: false, now: DateTime.now());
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
      if (past.isNotEmpty) bookAgainRow(past.first, byId[past.first.barberId]!),
      if (recent.isNotEmpty) ...[
        Row(children: [
          const Expanded(child: Padding(
            padding: EdgeInsets.only(top: 12, bottom: 7),
            child: Text('Recently viewed', style: TextStyle(
              color: AppColors.text, fontSize: 14, fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            )),
          )),
          if (recent.length > 2)
            TextButton(onPressed: () => showRecentShops(recent),
                child: const Text('See all', style: TextStyle(color: AppColors.primary))),
        ]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final shop in recent) recentShopTile(shop),
          ]),
        ),
      ],
    ]);
  }

  Widget bookAgainRow(CustomerAppointment visit, ShopModel shop) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: const Color(0xFFE3F7EE),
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
              ClipOval(child: SizedBox.square(dimension: 40, child: ShopPhoto(shop: shop))),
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
              const DecoratedBox(
                decoration: ShapeDecoration(color: AppColors.primary, shape: StadiumBorder()),
                child: Padding(padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text('Rebook', style: TextStyle(color: Colors.white,
                        fontWeight: FontWeight.w600, fontSize: 12))),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget recentShopTile(ShopModel shop) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        onTap: () => openShopDetails(shop),
        child: SizedBox(width: 126, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(14),
                child: SizedBox(width: 126, height: 82, child: ShopPhoto(shop: shop))),
            const SizedBox(height: 6),
            Text(shop.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Text(shopDistanceLabel(currentLocation, shop) ?? shop.priceLabel,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
          ],
        )),
      ),
    );
  }

  void _service(String id) {
    final selected = filters.serviceIds.length == 1 && filters.serviceIds.first == id;
    _applyServices(selected ? const [] : [id]);
  }

  Future<void> _openServices() async {
    final uid = favouriteAccountId;
    FocusScope.of(context).unfocus();
    final ids = await CustomerServiceSheet.show(
      context,
      shops: shops.where((shop) => shop.acceptingClients).toList(),
      initialIds: filters.serviceIds,
    );
    if (!mounted || uid != favouriteAccountId || ids == null) return;
    _applyServices(ids);
  }

  void _applyServices(List<String> ids) {
    setState(() => filters = ShopFilters(
      sort: filters.sort,
      serviceIds: ids,
      maxPrice: filters.maxPrice,
      favouritesOnly: filters.favouritesOnly,
      minimumRating: filters.minimumRating,
    ));
  }

  // Service selections have their own clear button beside the picker.
  int get _otherFilterCount =>
      filters.activeCount - (filters.serviceIds.isEmpty ? 0 : 1);

  Widget quickFilters() {
    final ids = filters.serviceIds;
    final canOpen = !discoverLoading && !shopDataError;

    Widget shortcut(String label, IconData icon, VoidCallback? onTap) {
      return ActionChip(
        onPressed: onTap,
        avatar: Icon(icon, size: 17, color: AppColors.primary),
        label: Text(label),
        labelStyle: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text,
        ),
        shape: const StadiumBorder(),
        side: const BorderSide(color: AppColors.avatar),
        backgroundColor: AppColors.selected,
        labelPadding: const EdgeInsets.symmetric(horizontal: 5),
      );
    }

    if (ids.isEmpty) {
      return Wrap(
        spacing: 6,
        children: [
          shortcut('All services', Icons.grid_view_rounded, canOpen ? _openServices : null),
          shortcut('Haircut', Icons.content_cut_rounded, () => _service('haircut')),
          shortcut('Beard', Icons.face_rounded, () => _service('beard')),
        ],
      );
    }

    final names = {for (final service in serviceCatalog) service.id: service.name};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              shortcut('Edit services', Icons.tune_rounded, canOpen ? _openServices : null),
              TextButton(
                onPressed: () => _applyServices(const []),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: Text(ids.length == 1 ? 'Clear service' : 'Clear all services'),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final id in ids)
              InputChip(
                label: Text(names[id] ?? id, overflow: TextOverflow.ellipsis),
                labelStyle: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary,
                ),
                backgroundColor: AppColors.avatar,
                shape: const StadiumBorder(),
                side: BorderSide.none,
                deleteIcon: const Icon(Icons.close_rounded, size: 18),
                deleteIconColor: AppColors.primary,
                deleteButtonTooltipMessage: 'Remove ${names[id] ?? id}',
                onDeleted: () => _applyServices(ids.where((item) => item != id).toList()),
              ),
          ],
        ),
      ],
    );
  }

  Widget _shopHeading() {
    final searching = searchController.text.trim().isNotEmpty;
    final title = searching ? 'Search results' :
    browseAll || currentLocation == null ? 'All shops' : 'Nearby';
    return Row(children: [
      Expanded(child: Text(title, style: const TextStyle(
        fontWeight: FontWeight.w700, fontSize: 19, color: AppColors.text,
      ))),
      filterButton(),
    ]);
  }

  Widget _picks(List<ShopModel> shops) {
    final picks = _rankShops(shops).take(3);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 6),
      const Row(children: [
        Icon(Icons.auto_awesome_rounded, size: 18, color: AppColors.primary),
        SizedBox(width: 7),
        Expanded(child: Text('Recommended', style: TextStyle(
          fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text,
        ))),
      ]),
      const SizedBox(height: 12),
      for (final shop in picks) _pickCard(shop, shops.length == 1),
    ]);
  }

  Widget _pickCard(ShopModel shop, bool singleShop) {
    final feed = _ratings[shop.placeId];
    final distance = shopDistanceLabel(currentLocation, shop);
    // With one shop, highlight an actual service instead of repeating the hero.
    final menu = shop.offeredServices;
    final service = singleShop && menu.isNotEmpty
        ? menu.firstWhere((item) => item.id == 'haircut', orElse: () => menu.first)
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: () => openShopDetails(shop),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox.square(dimension: 68, child: ShopPhoto(shop: shop)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service?.name ?? shop.name, maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 3),
                  Text(service != null ? shop.name : distance ?? shop.address,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
                  const SizedBox(height: 5),
                  Wrap(spacing: 10, runSpacing: 3, children: [
                    Text(service == null ? shop.priceLabel : formatRupees(shop.priceOf(service)),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                    if (feed != null && feed.count > 0)
                      Text('★ ${feed.label}', style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.text,
                      )),
                  ]),
                ],
              )),
              const Icon(Icons.chevron_right_rounded, color: AppColors.primary, size: 20),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _faceCard() {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.avatar),
        gradient: const LinearGradient(colors: [
          Color(0xFFD9F5E8), Color(0xFFF5FCF9), Color(0xFFE2F6EE),
        ]),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _styleGuide,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              _ScanBadge(),
              SizedBox(width: 14),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Face Scan', style: TextStyle(color: AppColors.primary,
                      fontSize: 17, fontWeight: FontWeight.w700)),
                  Text('Explore styles by face shape',
                      style: TextStyle(fontSize: 12, color: AppColors.secondary)),
                ],
              )),
              SizedBox(width: 6),
              CircleAvatar(radius: 17, backgroundColor: AppColors.primary,
                  child: Icon(Icons.north_east_rounded, size: 18, color: Colors.white)),
            ]),
          ),
        ),
      ),
    );
  }

  Future<void> _styleGuide() async {
    const styles = {
      'Oval': 'Try a textured crop or a side part.',
      'Round': 'Try a high fade with a little height on top.',
      'Square': 'Try a soft taper with a layered top.',
      'Heart': 'Try a side-swept fringe with fuller sides.',
      'Long': 'Try a short fringe and keep some width at the sides.',
    };
    final chosen = await showModalBottomSheet<bool>(
      context: context, useSafeArea: true, showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Face shape guide', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Camera scanning is not available yet. Choose a shape to see style ideas.'),
          for (final item in styles.entries)
            ExpansionTile(title: Text(item.key), children: [
              Padding(padding: const EdgeInsets.all(14), child: Text(item.value)),
            ]),
          FilledButton(
            onPressed: () => Navigator.pop(sheet, true),
            child: const Text('Explore haircuts'),
          ),
        ]),
      )),
    );
    if (mounted && chosen == true && !(filters.serviceIds.length == 1 &&
        filters.serviceIds.contains('haircut'))) {
      _service('haircut');
    }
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

  List<ShopModel> _rankShops(List<ShopModel> matches) {
    final results = matches.toList();
    final position = {for (var i = 0; i < results.length; i++) results[i].placeId: i};
    final visits = _history?.appointments;
    final preferred = <String>{
      if (visits != null)
        for (final visit in visits)
          if (visit.canRepeat) ...visit.serviceIds,
    };
    // A first visit needs no history. Shrink tiny samples towards 3.5 stars.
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
    if (_pin == null && !browseAll && !locating && searchController.text.trim().isEmpty) {
      unawaited(locateCustomer());
    }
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
          switchingWorkspace || favouriteAccountId != uid) {
        return;
      }
      discoverRefreshKey.currentState?.show();
    });
  }

  // Returning from Android location settings should retry automatically.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted &&
        _pin == null && !locating && (currentLocation == null || usingLastKnownLocation)) {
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
    if (!mounted || locating) return _deviceLocation;
    setState(() {
      locating = true;
      locationMessage = null;
      // Keep the last list on screen until this request resolves.
      usingLastKnownLocation = _deviceLocation != null;
    });
    LatLng? recent;
    try {
      recent = await recentDeviceLocation();
      if (!mounted) return null;
      if (recent != null && _deviceLocation == null) {
        setState(() {
          _deviceLocation = recent;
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
        if (_deviceLocation != null) rethrow;
        location = await requestCustomerLocation();
      }
      if (!mounted) return null;
      setState(() {
        _deviceLocation = location;
        usingLastKnownLocation = false;
      });
      return location;
    } catch (error) {
      if (!mounted) return null;
      setState(() {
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
      });
      return _deviceLocation;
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
      home = AdminHomeScreen(onLogout: logout);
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
    if (user.id != edited.id) return;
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
        profilePhotoUrl: edited.profilePhotoUrl,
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
      profilePhotoUrl: user.profilePhotoUrl,
      appointmentReminders: reminders ?? user.appointmentReminders,
      bookingChanges: changes ?? user.bookingChanges,
      role: user.role,
      shopName: user.shopName,
    );
    final success = await userViewModel.editProfile(user.id, model);
    if (!mounted) return;
    if (!success) {
      showMessage(AppMessage.friendlyError(userViewModel.error),
          title: 'Unable to save preferences', type: MessageType.error);
    }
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
                  favouriteIds.contains(shop.placeId)) {
                return;
              }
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
                if (!isMap && index != 0) const CustomAppBar(),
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
        currentLocation: _deviceLocation,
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
    final ratingIds = (filters.needsRatings || _showPicks) && !loading && !error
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
            locationPanel(),
            const SizedBox(height: 10),
            searchRow(),
            const SizedBox(height: 12),
            quickFilters(),
            if (searchController.text.trim().isEmpty) ...[
              const SizedBox(height: 14),
              _faceCard(),
            ],
            const SizedBox(height: 12),
            _shopHeading(),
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
            if (!loading && !error) ...[
              if (waiting && filters.needsRatings)
                const Text('Checking ratings…'),
              if (cached)
                const Text('Showing saved ratings. Results may be incomplete offline.',
                    style: TextStyle(color: AppColors.secondary, fontSize: 12)),
              if (failed || cached)
                TextButton(
                  onPressed: () => setState(clearRatingListeners),
                  child: Text(failed ? 'Some ratings unavailable. Retry' : 'Refresh ratings'),
                ),
            ],
            const SizedBox(height: 10),
            if (searchController.text.trim().isNotEmpty)
              Row(children: [
                const Expanded(child: Text('Searching all areas')),
                TextButton.icon(
                  onPressed: () {
                    initialMapSearch = MapSearchResult(query: searchController.text.trim());
                    mapSearchVersion++;
                    changeTab(1);
                  },
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Map'),
                ),
              ]),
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
                  if (_otherFilterCount > 0)
                    TextButton(
                      onPressed: clearFilters,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                      ),
                      child: const Text('Reset all filters'),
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
              else if (results.isEmpty && filters.minimumRating != null && (failed || cached))
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Reconnect to check all shops or clear the rating filter.'),
                  )
                else
                  shopList(results),
            if (!loading && !error && _showPicks) ...[
              if (results.isNotEmpty) _picks(results),
              personalSections(),
              const SizedBox(height: 12),
              CustomerServiceGuide(
                shops: results,
                onSelect: _service,
                onViewAll: _openServices,
                onMap: () => changeTab(1),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _chooseLocation() async {
    final uid = favouriteAccountId;
    FocusScope.of(context).unfocus();
    final choice = await Navigator.push<CustomerLocationChoice>(
      context,
      MaterialPageRoute<CustomerLocationChoice>(
        builder: (_) => CustomerLocationPicker(
          shops: publishedShops,
          deviceLocation: _deviceLocation,
          pin: _pin,
        ),
      ),
    );
    if (!mounted || choice == null || uid != favouriteAccountId) return;

    final pin = choice.pin;
    setState(() {
      _pin = pin;
      // A text search spans all areas. Return to the chosen radius.
      searchController.clear();
      browseAll = false;
      initialMapSearch = pin == null ? null : MapSearchResult(query: '', place: pin);
      mapSearchVersion++;
    });
    if (pin == null && !locating) await locateCustomer();
  }

  Future<void> _restoreRadius(String uid, int version) async {
    try {
      final prefs = await AppPreferences.getPreferences();
      final value = prefs.getDouble('discover.radius.$uid');
      if (!mounted || version != _radiusVersion || favouriteAccountId != uid ||
          value == null || !value.isFinite || value <= 0) {
        return;
      }
      setState(() => _radius = value);
    } catch (_) {
      // Keep the standard distance if local preferences are unavailable.
    }
  }

  Future<void> _chooseRadius() async {
    final uid = favouriteAccountId;
    final result = await showModalBottomSheet<double>(
      context: context, isScrollControlled: true,
      useSafeArea: true, showDragHandle: true,
      builder: (_) => _RadiusSheet(initial: _km.split(' ').first),
    );
    if (!mounted || uid != favouriteAccountId || result == null) return;
    final version = ++_radiusVersion;
    setState(() {
      searchController.clear();
      browseAll = result == 0;
      if (!browseAll) _radius = result;
    });
    if (!browseAll && currentLocation == null && !locating) unawaited(locateCustomer());
    if (uid == null || browseAll) return;
    try {
      final prefs = await AppPreferences.getPreferences();
      if (version != _radiusVersion) return;
      final saved = await prefs.setDouble('discover.radius.$uid', result);
      if (!saved) throw StateError('Distance not saved');
    } catch (_) {
      if (mounted && uid == favouriteAccountId) {
        showMessage('Distance updated for this session only.');
      }
    }
  }

  Widget locationPanel() {
    final label = currentLocation == null
        ? (locating || initialLoading ? 'Locating…' : 'Set location')
        : _pin?.name ?? (usingLastKnownLocation ? 'Last known location' : 'Current location');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: InkWell(
          onTap: _chooseLocation,
          child: SizedBox(height: 48, child: Row(children: [
            const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 19),
            const SizedBox(width: 4),
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
            const Icon(Icons.expand_more, size: 16),
          ])),
        )),
        TextButton(
          onPressed: _chooseRadius,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            foregroundColor: AppColors.text, backgroundColor: AppColors.surface,
            side: const BorderSide(color: AppColors.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 86),
            child: FittedBox(fit: BoxFit.scaleDown,
                child: Text(browseAll || searchController.text.isNotEmpty ? 'All ▾' : '$_km ▾',
                    style: const TextStyle(fontSize: 13))),
          ),
        ),
        circleButton(Icons.favorite_border_rounded, openFavourites, tooltip: 'Favourites'),
        circleButton(Icons.notifications_none_rounded, _noticeReadReady ? openNotifications : null,
            tooltip: 'Notifications', showBadge: _noticeReadReady &&
                notices.any((n) => !_readNotices.contains(n.id))),
      ]),
      if (_pin == null && locationMessage != null) ...[
        Text(locationMessage!, style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        Wrap(children: [
          TextButton(onPressed: locating ? null : locateCustomer, child: const Text('Retry')),
          TextButton(onPressed: openLocationSettings, child: const Text('Location settings')),
        ]),
      ],
    ]);
  }

  Widget searchRow() {
    return CustomPaint(
      painter: const _MintWaves(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .94),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AppColors.avatar),
          boxShadow: const [BoxShadow(color: Color(0x15235F46), blurRadius: 15, offset: Offset(0, 5))],
        ),
        child: Row(children: [
          Expanded(child: TextField(
            readOnly: true, controller: searchController,
            onTap: discoverLoading ? null : openDiscoverSearch,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              border: InputBorder.none, hintText: 'Shop or area',
              prefixIcon: const Icon(Icons.search_rounded, size: 21),
              suffixIcon: searchController.text.isEmpty ? null : IconButton(
                onPressed: () => setState(searchController.clear),
                icon: const Icon(Icons.close, size: 17), tooltip: 'Clear search',
              ),
            ),
          )),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 16)),
            onPressed: discoverLoading ? null : openDiscoverSearch,
            child: const Text('Search'),
          ),
        ]),
      ),
    );
  }

  // Compact glass button, matching the face scan and bottom navigation.
  Widget filterButton() {
    final active = _otherFilterCount > 0;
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
              child: Text('$_otherFilterCount', style: const TextStyle(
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
                    ? 'No published shops within $_km of you.'
                    : 'Try a different search or change your filters.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.secondary),
              ),
              if (publishedShops.isNotEmpty && shops.isEmpty && !browseAll && currentLocation != null)
                TextButton(onPressed: () => setState(() => browseAll = true),
                    child: const Text('Show all shops')),
              TextButton(onPressed: () => context.read<ShopViewModel>().loadShops(),
                  child: const Text('Refresh shops')),
              if (_otherFilterCount > 0 || searchController.text.trim().isNotEmpty)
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

    return _ShopCarousel(
      key: ValueKey((browseAll, _radius, _pin?.point, filters, searchController.text, filtered.length)),
      shops: filtered,
      location: currentLocation,
      onOpen: openShopDetails,
      onHeart: toggleFavourite,
    );
  }
}

class _ShopCarousel extends StatefulWidget {
  const _ShopCarousel({super.key, required this.shops, required this.location,
    required this.onOpen, required this.onHeart});
  final List<ShopModel> shops;
  final LatLng? location;
  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<ShopModel> onHeart;

  @override
  State<_ShopCarousel> createState() => _ShopCarouselState();
}

class _ShopCarouselState extends State<_ShopCarousel> {
  final _pages = PageController(viewportFraction: .93, keepPage: false);
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Widget card(ShopModel shop, double height) {
    final distance = shopDistanceLabel(widget.location, shop);
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border)),
      child: InkWell(
        onTap: () => widget.onOpen(shop),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: height, child: Stack(fit: StackFit.expand, children: [
            ShopPhoto(shop: shop),
            Positioned(top: 10, right: 10, child: IconButton(
              tooltip: shop.isFavourite ? 'Remove favourite' : 'Add favourite',
              style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .90)),
              onPressed: () => widget.onHeart(shop),
              icon: AnimatedSwitcher(duration: const Duration(milliseconds: 180),
                  child: Icon(shop.isFavourite ? Icons.favorite : Icons.favorite_border_rounded,
                      key: ValueKey(shop.isFavourite),
                      color: shop.isFavourite ? AppColors.danger : AppColors.text)),
            )),
            if (distance != null)
              Positioned(left: 10, top: 13, child: DecoratedBox(
                decoration: const ShapeDecoration(color: Color(0xEDFFFFFF), shape: StadiumBorder()),
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    child: Text(distance, style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary))),
              )),
          ])),
          Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Row(children: [
                Expanded(flex: 3, child: Text(shop.name, maxLines: 1,
                    overflow: TextOverflow.ellipsis, style: const TextStyle(
                        fontSize: 17, color: AppColors.text, fontWeight: FontWeight.w700))),
                const SizedBox(width: 6),
                Expanded(flex: 2, child: Align(alignment: Alignment.centerRight,
                  child: ClipRect(child: SizedBox(
                    height: MediaQuery.textScalerOf(context).scale(13) * 1.6 + 4,
                    child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight,
                        child: ShopRatingRow(barberId: shop.placeId, fontSize: 13)),
                  )),
                )),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.location_on_outlined, size: 15, color: AppColors.secondary),
                Expanded(child: Text(shop.address.isEmpty ? 'Address not listed' : shop.address,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.secondary))),
                const SizedBox(width: 6),
                Flexible(child: Text(shop.priceLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                        color: AppColors.primary))),
              ]),
            ]),
          )),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.shops.length;
    final index = _index.clamp(0, count - 1);
    return LayoutBuilder(builder: (context, box) {
      final height = (box.maxWidth * .48).clamp(135.0, 245.0).toDouble();
      final caption = 24 + MediaQuery.textScalerOf(context).scale(17) * 3.25;
      return Column(children: [
        SizedBox(height: height + caption,
          child: count == 1 ? card(widget.shops.first, height) : PageView.builder(
            controller: _pages, padEnds: false, itemCount: count,
            onPageChanged: (page) => setState(() => _index = page),
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(right: 12),
              child: card(widget.shops[i], height),
            ),
          ),
        ),
        if (count > 1)
          Padding(padding: const EdgeInsets.symmetric(vertical: 12),
            child: count > 6 ? Text('${index + 1} / $count',
                style: const TextStyle(color: AppColors.secondary, fontSize: 12))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < count; i++)
                AnimatedContainer(duration: const Duration(milliseconds: 180),
                    width: index == i ? 16 : 7, height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(10),
                        color: index == i ? AppColors.primary : AppColors.avatar)),
            ]),
          )
        else
          const SizedBox(height: 12),
      ]);
    });
  }
}

class _RadiusSheet extends StatefulWidget {
  const _RadiusSheet({required this.initial});
  final String initial;

  @override
  State<_RadiusSheet> createState() => _RadiusSheetState();
}

class _RadiusSheetState extends State<_RadiusSheet> {
  late final _field = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _apply() {
    final text = _field.text.trim().replaceAll(',', '.');
    final km = double.tryParse(text);
    if (!RegExp(r'^\d*\.?\d+$').hasMatch(text) || km == null ||
        !km.isFinite || km <= 0) {
      setState(() => _error = 'Enter a positive distance in km.');
      return;
    }
    Navigator.pop(context, km);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Search radius', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(
          controller: _field, onSubmitted: (_) => _apply(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Show shops within', suffixText: 'km',
              errorText: _error, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (final km in [2, 5, 10, 20])
            ActionChip(label: Text('$km km'), onPressed: () => setState(() {
              _field.text = '$km';
              _error = null;
            })),
        ]),
        const SizedBox(height: 12),
        FilledButton(onPressed: _apply, child: const Text('Apply distance')),
        TextButton(onPressed: () => Navigator.pop(context, 0.0), child: const Text('All shops')),
      ]),
    ));
  }
}

class _MintWaves extends CustomPainter {
  const _MintWaves();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < 3; i++) {
      final shift = 9.0 * i;
      final band = Path()
        ..moveTo(-18, h * .45 + shift)
        ..cubicTo(w * .35, h + 42, w * .66, h - shift, w + 18, -14 + shift)
        ..lineTo(w + 18, 24 + shift)
        ..cubicTo(w * .55, h + 50 - shift, w * .25, h - 8, -18, h + shift)
        ..close();
      canvas.drawPath(band, Paint()..color = const Color(0x2636D99B));
    }
  }

  @override
  bool shouldRepaint(_MintWaves oldDelegate) => false;
}

// A sculpted glass mask. The gradients, facets and rim use no portrait assets.
class _ScanBadge extends StatelessWidget {
  const _ScanBadge();

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero : const Duration(milliseconds: 1450),
        curve: Curves.easeInOut,
        builder: (_, value, _) => CustomPaint(
          size: const Size.square(50),
          painter: _ScanIcon(value),
        ),
      ),
    );
  }
}

class _ScanIcon extends CustomPainter {
  const _ScanIcon(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 50, size.height / 50);
    final mask = Path()
      ..moveTo(25, 4)
      ..cubicTo(9, 4, 8, 15, 11, 29)
      ..quadraticBezierTo(12, 39, 25, 46)
      ..quadraticBezierTo(38, 39, 39, 29)
      ..cubicTo(42, 15, 41, 4, 25, 4);
    canvas.drawShadow(mask, const Color(0xFF095444), 3, false);
    canvas.drawPath(mask, Paint()..shader = const RadialGradient(
      center: Alignment(-.42, -.55), radius: .88,
      colors: [Color(0xFFEDFFF9), Color(0xFF75E4C0), Color(0xFF13856C), Color(0xFF063D37)],
      stops: [0, .34, .75, 1],
    ).createShader(const Rect.fromLTWH(9, 4, 32, 42)));
    canvas.drawPath(Path()..moveTo(25, 14)..lineTo(25, 30)..lineTo(20, 29)..close(),
        Paint()..color = const Color(0x99FFFFFF));
    canvas.drawPath(Path()..moveTo(25, 14)..lineTo(25, 30)..lineTo(30, 29)..close(),
        Paint()..color = const Color(0x55245249));
    final pen = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round..color = const Color(0xFF064F43);
    for (final x in [1.0, -1.0]) {
      canvas.save();
      canvas.translate(25, 25);
      canvas.scale(x, 1);
      canvas.drawPath(Path()..moveTo(4, -4)..quadraticBezierTo(7, -1, 10, -4), pen);
      for (final y in [1.0, -1.0]) {
        canvas.drawPath(Path()..moveTo(15, 21*y)..lineTo(19, 21*y)
          ..quadraticBezierTo(22, 21*y, 22, 18*y)..lineTo(22, 14*y), pen);
      }
      canvas.restore();
    }
    final y = 9 + 17 * progress + 19 * (1 - (progress * 2 - 1).abs());
    canvas.drawLine(Offset(4, y), Offset(46, y),
        Paint()..color = const Color(0xFFD9FFF6)..strokeWidth = 1.4);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScanIcon oldDelegate) => progress != oldDelegate.progress;
}