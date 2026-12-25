import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../constants/shared/service_catalog.dart';
import '../model/barber_schedule_model.dart';
import '../model/shared/booking_slot.dart';
import '../model/shared/user_model.dart';
import '../viewmodel/barber_booking_view_model.dart';
import '../viewmodel/shared/shop_view_model.dart';
import '../viewmodel/shared/user_view_model.dart';
import '../widgets/shared/app_message.dart';
import '../widgets/barber_booking_warning.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_menu_preview_sheet.dart';
import '../widgets/barber_own_service_sheet.dart';
import '../widgets/barber_switch.dart';
import '../widgets/barber_sync_banner.dart';
import '../widgets/barber_toast.dart';
import '../model/shared/shop_model.dart';
import '../widgets/shared/shop_photo.dart';
import 'barber_shop_location_screen.dart';

/// Services tab: the barber ticks which services from the shared menu they
/// offer and can set their own price for each one. A service without its own
/// price uses the standard price from [serviceCatalog]. The salon can also add
/// services of its own.
class BarberEditServicesScreen extends StatefulWidget {
  const BarberEditServicesScreen({super.key});

  @override
  State<BarberEditServicesScreen> createState() => _BarberEditServicesScreenState();
}

/// A heading on the menu and the catalog ids listed under it.
class _ServiceGroup {
  const _ServiceGroup(this.title, this.icon, this.ids);
  final String title;
  final IconData icon;
  final List<String> ids;
}

// Display grouping only; ids and standard prices come from serviceCatalog.
// Any catalog service not listed here falls into "More".
const _groups = [
  _ServiceGroup('Hair', Icons.content_cut, ['haircut', 'styling', 'colouring', 'hair_wash']),
  _ServiceGroup('Beard & shave', Icons.face_outlined, ['beard', 'shaving']),
  _ServiceGroup('Face care', Icons.spa_outlined, ['facial_wash', 'facial_treatment']),
  _ServiceGroup('More', Icons.more_horiz, ['other_grooming']),
];

// Services the salon added itself, shown above the shared menu.
const _ownGroup = _ServiceGroup('Your services', Icons.star_outline, []);

const _serviceIcons = <String, IconData>{
  'haircut': Icons.content_cut,
  'styling': Icons.auto_awesome_outlined,
  'colouring': Icons.palette_outlined,
  'hair_wash': Icons.water_drop_outlined,
  'beard': Icons.face_outlined,
  'shaving': Icons.face_retouching_natural,
  'facial_wash': Icons.clean_hands_outlined,
  'facial_treatment': Icons.spa_outlined,
  'other_grooming': Icons.more_horiz,
};

/// Which services the list shows.
enum _Show { all, offered, notOffered }

/// Where the barber's public listing stands, shown on the summary card.
enum _ListingState { live, outdated, hidden, notOnMap, checking }

class _BarberEditServicesScreenState extends State<BarberEditServicesScreen> {
  // Ids being saved, so their boxes show progress and can't be tapped twice.
  Set<String> savingIds = {};
  bool syncing = false;

  bool get _busy => savingIds.isNotEmpty || syncing;

  // Search box and filter chips above the list.
  final search = TextEditingController();
  _Show show = _Show.all;

  // Titles of the groups the owner has folded shut. Searching opens them all.
  final Set<String> closed = {};

  bool _isOpen(_ServiceGroup group) => _filtering || !closed.contains(group.title);

  void _toggleOpen(_ServiceGroup group) => setState(() {
        if (!closed.remove(group.title)) closed.add(group.title);
      });

  String get _query => search.text.trim().toLowerCase();
  bool get _filtering => _query.isNotEmpty || show != _Show.all;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  // True when [s] matches the search words and the chosen chip.
  bool _visible(CatalogService s, List<String> offered) {
    if (show == _Show.offered && !offered.contains(s.id)) return false;
    if (show == _Show.notOffered && offered.contains(s.id)) return false;
    final name = s.name.toLowerCase();
    return _query.split(RegExp(r'\s+')).every(name.contains);
  }

  void _clearFilters() => setState(() {
        search.clear();
        show = _Show.all;
      });

  @override
  void initState() {
    super.initState();
    // Load the published listing so the summary and Shop profile card are right.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = context.read<UserViewModel>().users?.id;
      final shops = context.read<ShopViewModel>();
      if (id != null && !shops.myShopLoaded) shops.loadMyShop(id);
    });
  }

  // Catalog services grouped for display, in catalog order inside each group.
  List<(_ServiceGroup, List<CatalogService>)> get _menu {
    final grouped = <(_ServiceGroup, List<CatalogService>)>[];
    final placed = <String>{};
    for (final g in _groups) {
      final items = [for (final s in serviceCatalog) if (g.ids.contains(s.id)) s];
      placed.addAll(items.map((s) => s.id));
      if (items.isNotEmpty) grouped.add((g, items));
    }
    // A service the admin adds later still shows up, under "More".
    final rest = [for (final s in serviceCatalog) if (!placed.contains(s.id)) s];
    if (rest.isNotEmpty) {
      final i = grouped.indexWhere((e) => e.$1.title == 'More');
      if (i >= 0) {
        grouped[i] = (grouped[i].$1, [...grouped[i].$2, ...rest]);
      } else {
        grouped.add((_groups.last, rest));
      }
    }
    return grouped;
  }

  // Only shared services and the salon's own are kept, so an old or unknown id
  // can't block the save (the rules reject other ids).
  List<String> _known(UserModel user) {
    final known = {for (final s in [...serviceCatalog, ...user.ownServices]) s.id};
    return [for (final id in user.services) if (known.contains(id)) id];
  }

  /// Save new services to the profile, then copy them to the listing.
  /// [changed] are the ids that show a spinner while this runs.
  Future<void> _save(List<String> services, Set<String> changed) async {
    final user = context.read<UserViewModel>().users;
    if (user == null) return;
    final stopped = {for (final id in _known(user)) if (!services.contains(id)) id};
    if (stopped.isNotEmpty && !await _okToStop(user.id, stopped, 'Stop anyway')) return;
    await _saveProfile(user.copyWith(services: services), changed);
  }

  // Asks first if customers have upcoming bookings for any of [ids].
  Future<bool> _okToStop(String salonId, Set<String> ids, String confirmLabel) async {
    final today = nepalToday();
    final dates = [
      for (var i = 0; i <= bookingHorizonDays; i++) BarberScheduleModel.dateKey(today.add(Duration(days: i))),
    ];
    final booked = await context.read<BarberBookingViewModel>().activeBookingsOn(salonId, dates);
    if (!mounted) return false;
    return confirmAffectedBookings(
      context,
      bookings: booked?.where((b) => b.serviceIds.any(ids.contains)).toList(),
      confirmLabel: confirmLabel,
      message: "Their bookings stay confirmed with this service, so you'll still need to do it or tell them.",
    );
  }

  /// Save the profile (services or prices), then copy it to the listing.
  Future<bool> _saveProfile(UserModel updated, Set<String> changed) async {
    final vm = context.read<UserViewModel>();
    if (vm.users == null || vm.loading || _busy) return false;

    setState(() => savingIds = changed);
    try {
      final ok = await vm.editProfile(updated.id, updated);
      if (!mounted) return false;
      if (!ok) {
        showBarberToast(context, AppMessage.friendlyError(vm.error));
        return false;
      }
      // Keep the boxes busy until the public listing has also synced.
      final synced = await context.read<ShopViewModel>().syncProfile(updated);
      if (!mounted) return true;
      if (!synced) {
        showBarberToast(context, 'Saved, but customers still see your old menu. Tap Retry above.');
      }
      return true;
    } finally {
      if (mounted) setState(() => savingIds = {});
    }
  }

  void _toggle(CatalogService service) {
    final user = context.read<UserViewModel>().users;
    if (user == null) return;
    final current = _known(user);
    _save(
      current.contains(service.id)
          ? [for (final id in current) if (id != service.id) id]
          : [...current, service.id],
      {service.id},
    );
  }

  // Open the sheet for one service and save its new price and time.
  Future<void> _editPrice(CatalogService service) async {
    final user = context.read<UserViewModel>().users;
    if (user == null || _busy) return;
    final price = priceFor(service, user.prices);
    final minutes = minutesFor(service, user.durations);
    final result = await showModalBottomSheet<(int, int)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PriceSheet(
        service: service,
        price: price,
        minutes: minutes,
        offered: user.services.contains(service.id),
      ),
    );
    if (result == null || !mounted) return;
    final (newPrice, newMinutes) = result;
    if (newPrice == price && newMinutes == minutes) return;

    // Standard values are not stored, so the salon's lists stay short.
    final prices = Map<String, int>.from(user.prices);
    final durations = Map<String, int>.from(user.durations);
    if (newPrice == service.price) {
      prices.remove(service.id);
    } else {
      prices[service.id] = newPrice;
    }
    if (newMinutes == service.minutes) {
      durations.remove(service.id);
    } else {
      durations[service.id] = newMinutes;
    }
    final ok = await _saveProfile(user.copyWith(prices: prices, durations: durations), {service.id});
    if (!ok || !mounted) return;
    if (newMinutes == minutes) {
      showBarberToast(context, '${service.name} is now ${formatRupees(newPrice)}');
    } else if (newPrice == price) {
      showBarberToast(context, '${service.name} now takes $newMinutes min');
    } else {
      showBarberToast(context, '${service.name} is now ${formatRupees(newPrice)} · $newMinutes min');
    }
  }

  // Open the form to add a service, or to edit or delete [service].
  Future<void> _openOwnService([CatalogService? service]) async {
    final user = context.read<UserViewModel>().users;
    if (user == null || _busy) return;
    final result = await showModalBottomSheet<OwnServiceResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BarberOwnServiceSheet(
        service: service,
        takenNames: [
          for (final s in [...serviceCatalog, ...user.ownServices])
            if (s.id != service?.id) s.name,
        ],
      ),
    );
    if (result == null || !mounted) return;

    final saved = result.service;
    if (result.delete && !await _okToStop(user.id, {saved.id}, 'Delete anyway')) return;
    if (!mounted) return;
    final others = [for (final s in user.ownServices) if (s.id != saved.id) s];
    final offered = _known(user);
    final UserModel updated;
    final String message;
    if (result.delete) {
      updated = user.copyWith(
        ownServices: others,
        services: [for (final id in offered) if (id != saved.id) id],
      );
      message = '${saved.name} deleted';
    } else if (service == null) {
      // A new service is offered straight away.
      updated = user.copyWith(ownServices: [...others, saved], services: [...offered, saved.id]);
      message = '${saved.name} added';
    } else {
      updated = user.copyWith(ownServices: [
        for (final s in user.ownServices) s.id == saved.id ? saved : s,
      ]);
      message = '${saved.name} updated';
    }
    final ok = await _saveProfile(updated, {saved.id});
    if (ok && mounted && !context.read<ShopViewModel>().needsSync) showBarberToast(context, message);
  }

  // Show the menu the way customers see it on the salon page.
  void _openPreview(_ListingState state) {
    final user = context.read<UserViewModel>().users;
    if (user == null) return;
    final note = switch (state) {
      _ListingState.notOnMap => "Customers can't find you until you add your salon location.",
      _ListingState.hidden => 'Hidden while "Accepting clients" is off in your profile.',
      _ListingState.outdated => 'Customers still see your older menu. Tap "Update now" to publish this one.',
      _ => null,
    };
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BarberMenuPreviewSheet(salon: user.copyWith(services: _known(user)), note: note),
    );
  }

  // Tick every service in a group, or clear them all if all are ticked.
  void _toggleGroup(List<CatalogService> items) {
    final user = context.read<UserViewModel>().users;
    if (user == null) return;
    final current = _known(user);
    final ids = items.map((s) => s.id).toSet();
    final allOn = ids.every(current.contains);
    _save(
      allOn
          ? [for (final id in current) if (!ids.contains(id)) id]
          : [...current, for (final id in ids) if (!current.contains(id)) id],
      allOn ? ids : {for (final id in ids) if (!current.contains(id)) id},
    );
  }

  // Re-publish the menu to an older listing without moving its pin or photo.
  Future<void> _syncServices() async {
    final user = context.read<UserViewModel>().users;
    final shops = context.read<ShopViewModel>();
    if (user == null || _busy || shops.loading) return;
    setState(() => syncing = true);
    try {
      final ok = await shops.syncProfile(user);
      if (!mounted) return;
      if (!ok) {
        showBarberToast(context, AppMessage.friendlyError(shops.syncError));
        return;
      }
      final loaded = await shops.loadMyShop(user.id);
      if (!mounted) return;
      if (!loaded) {
        showBarberToast(context, AppMessage.friendlyError(shops.error));
      } else if (shops.myShop == null) {
        showBarberToast(context, 'Publish your salon location first.');
      } else {
        showBarberToast(context, 'Your menu is live for customers');
      }
    } finally {
      if (mounted) setState(() => syncing = false);
    }
  }

  Future<void> _editShop() async {
    if (_busy) return;
    final user = context.read<UserViewModel>().users;
    if (user == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BarberShopLocationScreen(barber: user)),
    );
    if (saved == true && mounted) showBarberToast(context, 'Salon details saved');
  }

  _ListingState _listingState(UserModel? user, ShopModel? shop, ShopViewModel shops) {
    if (!shops.myShopLoaded) return _ListingState.checking;
    if (shop == null) return _ListingState.notOnMap;
    if (user != null && !user.acceptingClients) return _ListingState.hidden;
    final published = shop.services.toSet();
    final mine = user == null ? published : _known(user).toSet();
    if (shops.needsSync || published.length != mine.length || !published.containsAll(mine)) {
      return _ListingState.outdated;
    }
    return _ListingState.live;
  }

  // ---- Pieces of the screen -------------------------------------------

  // White card, like the profile stats: how many services, starting price
  // and listing status.
  Widget _summary(List<String> offered, Map<String, int> prices, List<CatalogService> own, _ListingState state) {
    final from = startingPriceFor(offered, prices, own);
    final (label, icon) = switch (state) {
      _ListingState.live => ('Live for customers', Icons.check_circle),
      _ListingState.outdated => ('Customers see an older menu', Icons.sync_problem),
      _ListingState.hidden => ('Hidden · not accepting clients', Icons.visibility_off_outlined),
      _ListingState.notOnMap => ('Not on the map yet', Icons.location_off_outlined),
      _ListingState.checking => ('Checking your listing...', Icons.hourglass_empty),
    };

    final live = state == _ListingState.live;

    Widget stat(String value, String caption) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: barberText(20, weight: FontWeight.w700, spacing: -0.4)),
              const SizedBox(height: 2),
              Text(caption, style: barberText(11.5, color: BarberColors.muted)),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              stat('${offered.length}/${serviceCatalog.length + own.length}', 'services offered'),
              Container(width: 1, height: 36, color: BarberColors.line),
              const SizedBox(width: 16),
              stat(from == null ? '—' : formatRupees(from), 'starting price'),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
            decoration: BoxDecoration(
              // Green when customers see the menu, amber when something needs doing.
              color: live ? BarberColors.mint.withValues(alpha: 0.6) : BarberColors.cream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(icon, size: 16, color: live ? BarberColors.green : BarberColors.amber),
                const SizedBox(width: 7),
                Expanded(child: Text(label, style: barberText(12.5, weight: FontWeight.w600))),
                if (state == _ListingState.outdated)
                  TextButton(
                    onPressed: _busy ? null : _syncServices,
                    style: TextButton.styleFrom(
                      foregroundColor: BarberColors.green,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(syncing ? 'Updating...' : 'Update now',
                        style: barberText(12.5, weight: FontWeight.w700, color: BarberColors.green)),
                  )
                else if (state == _ListingState.notOnMap)
                  TextButton(
                    onPressed: _busy ? null : _editShop,
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    child: Text('Add location',
                        style: barberText(12.5, weight: FontWeight.w700, color: BarberColors.green)),
                  )
                else
                  const SizedBox(height: 36),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Group title with its count. Tap it to fold the group open or shut.
  Widget _groupHeader(_ServiceGroup group, List<CatalogService> items, List<String> offered) {
    final on = items.where((s) => offered.contains(s.id)).length;
    final allOn = on == items.length;
    final open = _isOpen(group);
    final count = items.isEmpty ? '' : '$on of ${items.length} offered';
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              expanded: open,
              label: '${group.title}${count.isEmpty ? '' : ', $count'}',
              excludeSemantics: true,
              child: InkWell(
                // Searching shows every match, so folding is off meanwhile.
                onTap: _filtering ? null : () => _toggleOpen(group),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(group.icon, size: 16, color: BarberColors.green),
                      const SizedBox(width: 7),
                      // Title and count shrink with "..." on very narrow screens.
                      Expanded(
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(
                              text: group.title.toUpperCase(),
                              style: barberText(11, weight: FontWeight.w700, color: BarberColors.green, spacing: 1.3),
                            ),
                            if (count.isNotEmpty)
                              TextSpan(text: '   $count', style: barberText(11.5, color: BarberColors.muted)),
                          ]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (!_filtering)
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: const Duration(milliseconds: 180),
                          child: const Icon(Icons.expand_more, size: 22, color: BarberColors.muted),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (open && items.length > 1 && !_filtering)
            InkWell(
              onTap: _busy ? null : () => _toggleGroup(items),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Text(allOn ? 'Clear' : 'Select all',
                    style: barberText(12, weight: FontWeight.w700,
                        color: _busy ? BarberColors.muted : BarberColors.green)),
              ),
            ),
        ],
      ),
    );
  }

  // One service: the top part turns it on or off, the bottom part changes
  // its price (or opens the form, for the salon's own services).
  Widget _serviceTile(CatalogService s, {
    required bool on,
    required bool busy,
    required bool setsPrice,
    required int price,
    required int minutes,
  }) {
    final custom = price != s.price;
    final ownTime = minutes != s.minutes;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: on ? const Color(0xFFF2F8F4) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: on ? BarberColors.green.withValues(alpha: 0.45) : BarberColors.line,
            width: on ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              checked: on,
              label: '${on ? 'Stop offering' : 'Offer'} ${s.name}, $minutes minutes, ${formatRupees(price)}',
              excludeSemantics: true,
              child: InkWell(
                onTap: _busy ? null : () => _toggle(s),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: on ? BarberColors.green : BarberColors.soft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(_serviceIcons[s.id] ?? Icons.star_outline, size: 20,
                            color: on ? Colors.white : BarberColors.muted),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.name, style: barberText(15, weight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.schedule, size: 13, color: BarberColors.muted),
                                    const SizedBox(width: 3),
                                    Text('$minutes min',
                                        style: barberText(12,
                                            weight: ownTime ? FontWeight.w700 : FontWeight.w400,
                                            color: ownTime ? BarberColors.greenDark : BarberColors.muted)),
                                  ],
                                ),
                                // The usual time, when the salon takes its own.
                                if (ownTime && !isOwnService(s.id))
                                  Text('Standard ${s.minutes} min', style: barberText(12, color: BarberColors.muted)),
                                // The usual price, when the salon charges its own.
                                if (custom && !isOwnService(s.id))
                                  Text('Standard ${formatRupees(s.price)}',
                                      style: barberText(12, color: BarberColors.muted)),
                                if (setsPrice)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: BarberColors.cream,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text('Starting price',
                                        style: barberText(10.5, weight: FontWeight.w700, color: BarberColors.amber)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // The switch shows the state; the whole row is the tap area.
                      busy
                          ? const SizedBox(
                              width: 46,
                              height: 27,
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: BarberColors.green),
                                ),
                              ),
                            )
                          : IgnorePointer(child: BarberSwitch(value: on, onChanged: (_) {})),
                    ],
                  ),
                ),
              ),
            ),
            _priceButton(s, price, custom: custom, on: on),
          ],
        ),
      ),
    );
  }

  // Bottom strip of a tile: the price, and what tapping it does.
  Widget _priceButton(CatalogService s, int price, {required bool custom, required bool on}) {
    final own = isOwnService(s.id);
    final caption = own ? 'Your service' : custom ? 'Your price' : 'Standard price';
    return Semantics(
      button: true,
      label: own
          ? 'Edit ${s.name}, ${formatRupees(price)}'
          : 'Change price or time for ${s.name}, now ${formatRupees(price)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: _busy ? null : () => own ? _openOwnService(s) : _editPrice(s),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: on ? Colors.white.withValues(alpha: 0.7) : BarberColors.paper,
            border: const Border(top: BorderSide(color: BarberColors.line)),
          ),
          child: Row(
            children: [
              Text(formatRupees(price),
                  style: barberText(15, weight: FontWeight.w700,
                      color: on || custom ? BarberColors.ink : BarberColors.muted)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: barberText(11.5, color: BarberColors.muted),
                ),
              ),
              // On a narrow screen with big text the words shorten; the price never does.
              Flexible(
                child: Text(own ? 'Edit' : 'Change',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: barberText(13, weight: FontWeight.w700, color: BarberColors.green)),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.edit_outlined, size: 15, color: BarberColors.green),
            ],
          ),
        ),
      ),
    );
  }


  // Below the salon's own services: a short note and the Add button.
  Widget _addOwnService(int count) {
    final full = count >= maxOwnServices;
    final note = full
        ? 'You have added $maxOwnServices services, the most allowed. Delete one to add another.'
        : count == 0
            ? 'Offer something not on the list below? Add it with your own name, time and price.'
            : count > maxOwnServicesPerBooking
                ? 'Customers can pick up to $maxOwnServicesPerBooking of these in one booking.'
                : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(note, style: barberText(12.5, color: BarberColors.muted, height: 1.35)),
          ),
        BarberButton(
          label: 'Add service',
          icon: Icons.add,
          expand: true,
          variant: BarberButtonVariant.secondary,
          onPressed: full || _busy ? null : () => _openOwnService(),
        ),
      ],
    );
  }

  // Search box with a clear button, then All / Offered / Not offered.
  Widget _searchBar(int total, int offeredCount) {
    Widget chip(_Show value, String label) => ChoiceChip(
          label: Text(label),
          selected: show == value,
          showCheckmark: false,
          selectedColor: BarberColors.mint,
          backgroundColor: Colors.white,
          side: BorderSide(color: show == value ? BarberColors.green : BarberColors.line),
          labelStyle: barberText(12.5, weight: FontWeight.w700,
              color: show == value ? BarberColors.green : BarberColors.ink),
          onSelected: (_) => setState(() => show = value),
        );

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('service-search'),
            controller: search,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            style: barberText(14.5, weight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'Search services',
              hintStyle: barberText(14.5, color: BarberColors.muted),
              prefixIcon: const Icon(Icons.search, size: 20, color: BarberColors.muted),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close, size: 18, color: BarberColors.muted),
                      onPressed: () => setState(search.clear),
                    ),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: BarberColors.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: BarberColors.green, width: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 4,
            children: [
              chip(_Show.all, 'All $total'),
              chip(_Show.offered, 'Offered $offeredCount'),
              chip(_Show.notOffered, 'Not offered ${total - offeredCount}'),
            ],
          ),
        ],
      ),
    );
  }

  // Shown when the search and chip hide every service.
  Widget _noMatches() {
    final words = _query.isEmpty ? 'this filter' : '"${search.text.trim()}"';
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BarberColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text('No services match $words', textAlign: TextAlign.center,
              style: barberText(14, weight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text("Can't find it? Add it as your own service.", textAlign: TextAlign.center,
              style: barberText(12.5, color: BarberColors.muted)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              TextButton(
                onPressed: _clearFilters,
                child: Text('Show all', style: barberText(13.5, weight: FontWeight.w700, color: BarberColors.green)),
              ),
              TextButton(
                onPressed: _busy ? null : () => _openOwnService(),
                child: Text('Add service', style: barberText(13.5, weight: FontWeight.w700, color: BarberColors.green)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyNote() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BarberColors.cream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: BarberColors.amber),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Tick at least one service so customers can book you.',
                style: barberText(12.5, color: BarberColors.ink, height: 1.35)),
          ),
        ],
      ),
    );
  }

  Widget _shopCard(ShopModel? shop, String shopName, String address) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _editShop,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: BarberColors.line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              // The same photo customers see.
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 64,
                  height: 60,
                  child: shop == null
                      ? const ColoredBox(
                          color: BarberColors.soft,
                          child: Icon(Icons.storefront_outlined, color: BarberColors.muted),
                        )
                      : ShopPhoto(shop: shop),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shopName, style: barberText(14.5, weight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.place_outlined, size: 13, color: BarberColors.muted),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            address.isEmpty ? 'Add your salon address' : address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: barberText(12, color: BarberColors.muted, height: 1.3),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text('Edit', style: barberText(14, weight: FontWeight.w700, color: BarberColors.green)),
              const SizedBox(width: 6),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserViewModel>().users;
    final shops = context.watch<ShopViewModel>();
    final shop = shops.myShop;
    final offered = user == null ? const <String>[] : _known(user);
    final prices = user?.prices ?? const <String, int>{};
    final durations = user?.durations ?? const <String, int>{};
    final own = user?.ownServices ?? const <CatalogService>[];
    final cheapest = startingPriceFor(offered, prices, own);
    final shopName = (user?.shopName ?? '').isEmpty ? 'Your salon' : user!.shopName;
    final address = shop?.address ?? user?.address ?? '';
    // Every group with only the services the search and chip let through.
    final groups = [
      for (final (group, items) in [(_ownGroup, own), ..._menu])
        (group, items, [for (final s in items) if (_visible(s, offered)) s]),
    ];
    final total = serviceCatalog.length + own.length;

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: DecoratedBox(
        decoration: barberPageBackground,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 26, 18, 40),
            children: [
              const BarberSyncBanner(),
              const BarberHeading(
                eyebrow: 'YOUR BUSINESS',
                title: 'Services',
                copy: 'Tick the services you offer and set your own prices and times. Customers see them when they book you.',
              ),
              _summary(offered, prices, own, _listingState(user, shop, shops)),
              const SizedBox(height: 10),
              BarberButton(
                label: 'See what customers see',
                icon: Icons.visibility_outlined,
                variant: BarberButtonVariant.secondary,
                small: true,
                expand: true,
                onPressed: () => _openPreview(_listingState(user, shop, shops)),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.sell_outlined, size: 14, color: BarberColors.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('Tap Change to set your own price or time. Customers book what is shown here.',
                        style: barberText(11.5, color: BarberColors.muted)),
                  ),
                ],
              ),
              if (offered.isEmpty) _emptyNote(),
              _searchBar(total, offered.length),
              if (groups.every((g) => g.$3.isEmpty) && _filtering) _noMatches(),

              // The salon's own services, then the shared menu, with a tick box each.
              // While searching, groups with no matching service are hidden.
              for (final (group, items, shown) in groups)
                if (shown.isNotEmpty || (!_filtering && group == _ownGroup)) ...[
                _groupHeader(group, items, offered),
                if (_isOpen(group))
                for (final s in shown)
                  _serviceTile(
                    s,
                    on: offered.contains(s.id),
                    busy: savingIds.contains(s.id),
                    price: priceFor(s, prices),
                    minutes: minutesFor(s, durations),
                    // Mark the service that decides the starting price (only
                    // when the barber offers more than one).
                    setsPrice: offered.length > 1 && offered.contains(s.id) && priceFor(s, prices) == cheapest,
                  ),
                if (group == _ownGroup && !_filtering && _isOpen(group)) _addOwnService(own.length),
              ],

              // Shop profile (mini-shop)
              const BarberSectionRow('Salon profile'),
              _shopCard(shop, shopName, address),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to change one service's price. Returns the new price, or null
/// when the barber closes it.
class _PriceSheet extends StatefulWidget {
  const _PriceSheet({required this.service, required this.price, required this.minutes, required this.offered});

  final CatalogService service;
  final int price;
  final int minutes; // the salon's time for it now
  final bool offered;

  @override
  State<_PriceSheet> createState() => _PriceSheetState();
}

class _PriceSheetState extends State<_PriceSheet> {
  late final amount = TextEditingController(text: '${widget.price}');
  late int minutes = widget.minutes;

  int? get _price => int.tryParse(amount.text);

  bool get _valid {
    final price = _price;
    return price != null && price >= minServicePrice && price <= maxServicePrice;
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  // The −50 / +50 buttons, kept inside the allowed range.
  void _add(int change) {
    var price = (_price ?? widget.service.price) + change;
    if (price < minServicePrice) price = minServicePrice;
    if (price > maxServicePrice) price = maxServicePrice;
    setState(() => amount.text = '$price');
  }

  // The −5 / +5 time buttons, kept between 5 and 180 minutes.
  void _addMinutes(int change) {
    setState(() => minutes = (minutes + change).clamp(minServiceMinutes, maxServiceMinutes));
  }

  String get _timeHint {
    final standard = widget.service.minutes;
    if (minutes == standard) return 'Same as the standard time';
    if (minutes > standard) return '${minutes - standard} min longer than standard';
    return '${standard - minutes} min shorter than standard';
  }

  // A short line under the field: the limit, or how it compares to standard.
  (String, Color) get _hint {
    final price = _price;
    final standard = widget.service.price;
    if (!_valid) {
      return ('Enter a price from ${formatRupees(minServicePrice)} to ${formatRupees(maxServicePrice)}', BarberColors.red);
    }
    if (price == standard) return ('Same as the standard price', BarberColors.muted);
    if (price! > standard) return ('${formatRupees(price - standard)} more than standard', BarberColors.muted);
    return ('${formatRupees(standard - price)} less than standard', BarberColors.muted);
  }

  Widget _stepButton(String label, int change, {bool time = false}) {
    return Expanded(
      child: OutlinedButton(
        onPressed: () => time ? _addMinutes(change) : _add(change),
        style: OutlinedButton.styleFrom(
          foregroundColor: BarberColors.green,
          side: const BorderSide(color: BarberColors.line),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(label, style: barberText(14, weight: FontWeight.w700, color: BarberColors.green)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    final (hint, hintColor) = _hint;
    final changed = _price != widget.price || minutes != widget.minutes;
    final standard = _price == s.price && minutes == s.minutes;
    final wasStandard = widget.price == s.price && widget.minutes == s.minutes;
    return Padding(
      // Lift the sheet above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
        child: SafeArea(
          top: false,
          // Scrolls on small phones with the keyboard open.
          child: SingleChildScrollView(
           child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(color: BarberColors.line, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Text('PRICE AND TIME', style: barberText(11, weight: FontWeight.w700, color: BarberColors.green, spacing: 1.4)),
              const SizedBox(height: 4),
              Text(s.name, style: barberText(20, weight: FontWeight.w700, spacing: -0.3)),
              const SizedBox(height: 3),
              Text('Standard ${formatRupees(s.price)} · ${s.minutes} min',
                  style: barberText(12.5, color: BarberColors.muted)),
              const SizedBox(height: 16),
              TextField(
                key: const Key('price-field'),
                controller: amount,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                onChanged: (_) => setState(() {}),
                style: barberText(28, weight: FontWeight.w700),
                decoration: InputDecoration(
                  prefixText: 'Rs. ',
                  prefixStyle: barberText(28, weight: FontWeight.w700, color: BarberColors.muted),
                  filled: true,
                  fillColor: BarberColors.soft,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 8),
              Text(hint, style: barberText(12.5, weight: FontWeight.w600, color: hintColor)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _stepButton('− 50', -50),
                  const SizedBox(width: 10),
                  _stepButton('+ 50', 50),
                ],
              ),
              const SizedBox(height: 18),
              Text('Time', style: barberText(13, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(
                children: [
                  _stepButton('− 5', -5, time: true),
                  SizedBox(
                    width: 96,
                    child: Text('$minutes min',
                        key: const Key('minutes-value'),
                        textAlign: TextAlign.center,
                        style: barberText(20, weight: FontWeight.w700)),
                  ),
                  _stepButton('+ 5', 5, time: true),
                ],
              ),
              const SizedBox(height: 6),
              Text(_timeHint, style: barberText(12.5, weight: FontWeight.w600, color: BarberColors.muted)),
              if (minutes != widget.minutes) ...[
                const SizedBox(height: 4),
                Text('Customers book the new time from now on. Booked appointments keep theirs.',
                    style: barberText(12, color: BarberColors.muted, height: 1.35)),
              ],
              if (!widget.offered) ...[
                const SizedBox(height: 12),
                Text("You don't offer this yet. Customers see the price once you tick it.",
                    style: barberText(12, color: BarberColors.amber, height: 1.35)),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _valid && changed ? () => Navigator.pop(context, (_price!, minutes)) : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: BarberColors.green,
                    disabledBackgroundColor: BarberColors.green.withValues(alpha: 0.4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Save', style: barberText(15, weight: FontWeight.w700, color: Colors.white)),
                ),
              ),
              if (!wasStandard || !standard)
                TextButton(
                  onPressed: () => Navigator.pop(context, (s.price, s.minutes)),
                  child: Text('Use standard (${formatRupees(s.price)} · ${s.minutes} min)',
                      style: barberText(13.5, weight: FontWeight.w700, color: BarberColors.green)),
                ),
            ],
           ),
          ),
        ),
      ),
    );
  }
}
