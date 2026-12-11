import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../constants/service_catalog.dart';
import '../model/user_model.dart';
import '../viewmodel/shop_view_model.dart';
import '../viewmodel/user_view_model.dart';
import '../widgets/app_message.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_sync_banner.dart';
import '../widgets/barber_toast.dart';
import '../widgets/shop_model.dart';
import '../widgets/shop_photo.dart';
import 'barber_shop_location_screen.dart';

/// Services tab: the barber ticks which services from the shared menu they
/// offer. Prices come from the Super Admin's menu ([serviceCatalog]).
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

// Display grouping only; ids and prices still come from serviceCatalog.
// Any catalog service not listed here falls into "More".
const _groups = [
  _ServiceGroup('Hair', Icons.content_cut, ['haircut', 'styling', 'colouring', 'hair_wash']),
  _ServiceGroup('Beard & shave', Icons.face_outlined, ['beard', 'shaving']),
  _ServiceGroup('Face care', Icons.spa_outlined, ['facial_wash', 'facial_treatment']),
  _ServiceGroup('More', Icons.more_horiz, ['other_grooming']),
];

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

/// Where the barber's public listing stands, shown on the summary card.
enum _ListingState { live, outdated, hidden, notOnMap, checking }

class _BarberEditServicesScreenState extends State<BarberEditServicesScreen> {
  // Ids being saved, so their boxes show progress and can't be tapped twice.
  Set<String> savingIds = {};
  bool syncing = false;

  bool get _busy => savingIds.isNotEmpty || syncing;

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

  // Only ids from the shared catalog are kept, so an old or unknown id
  // can't block the save (the rules reject ids outside the catalog).
  List<String> _known(UserModel user) {
    final known = {for (final s in serviceCatalog) s.id};
    return [for (final id in user.services) if (known.contains(id)) id];
  }

  /// Save a new service list to the profile, then copy it to the listing.
  /// [changed] are the ids that show a spinner while this runs.
  Future<void> _save(List<String> services, Set<String> changed) async {
    final vm = context.read<UserViewModel>();
    final user = vm.users;
    if (user == null || vm.loading || _busy) return;
    final updated = user.copyWith(services: services);

    setState(() => savingIds = changed);
    try {
      final ok = await vm.editProfile(user.id, updated);
      if (!mounted) return;
      if (!ok) {
        showBarberToast(context, AppMessage.friendlyError(vm.error));
        return;
      }
      // Keep the boxes busy until the public listing has also synced.
      final synced = await context.read<ShopViewModel>().syncProfile(updated);
      if (!mounted) return;
      if (!synced) {
        showBarberToast(context, 'Saved, but customers still see your old menu. Tap Retry above.');
      }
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
        showBarberToast(context, 'Publish your shop location first.');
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
    if (saved == true && mounted) showBarberToast(context, 'Shop details saved');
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

  // Green card: how many services, starting price and listing status.
  Widget _summary(List<String> offered, _ListingState state) {
    final from = startingPriceFor(offered);
    final (label, icon) = switch (state) {
      _ListingState.live => ('Live for customers', Icons.check_circle),
      _ListingState.outdated => ('Customers see an older menu', Icons.sync_problem),
      _ListingState.hidden => ('Hidden · not accepting clients', Icons.visibility_off_outlined),
      _ListingState.notOnMap => ('Not on the map yet', Icons.location_off_outlined),
      _ListingState.checking => ('Checking your listing...', Icons.hourglass_empty),
    };

    Widget stat(String value, String caption) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: barberText(22, weight: FontWeight.w800, color: Colors.white, spacing: -0.4)),
              const SizedBox(height: 2),
              Text(caption, style: barberText(11.5, color: const Color(0xFFC6D9CE))),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [BarberColors.green, BarberColors.greenDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              stat('${offered.length}/${serviceCatalog.length}', 'services offered'),
              Container(width: 1, height: 36, color: const Color(0x2EFFFFFF)),
              const SizedBox(width: 16),
              stat(from == null ? '—' : formatRupees(from), 'starting price'),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
            decoration: BoxDecoration(
              color: const Color(0x1FFFFFFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(icon, size: 16, color: Colors.white),
                const SizedBox(width: 7),
                Expanded(child: Text(label, style: barberText(12.5, weight: FontWeight.w700, color: Colors.white))),
                if (state == _ListingState.outdated)
                  TextButton(
                    onPressed: _busy ? null : _syncServices,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(syncing ? 'Updating...' : 'Update now',
                        style: barberText(12.5, weight: FontWeight.w800, color: Colors.white)),
                  )
                else if (state == _ListingState.notOnMap)
                  TextButton(
                    onPressed: _busy ? null : _editShop,
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    child: Text('Add location',
                        style: barberText(12.5, weight: FontWeight.w800, color: Colors.white)),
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

  Widget _groupHeader(_ServiceGroup group, List<CatalogService> items, List<String> offered) {
    final on = items.where((s) => offered.contains(s.id)).length;
    final allOn = on == items.length;
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 8),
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
                  style: barberText(11, weight: FontWeight.w800, color: BarberColors.green, spacing: 1.3),
                ),
                TextSpan(text: '   $on of ${items.length}', style: barberText(11.5, color: BarberColors.muted)),
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (items.length > 1)
            InkWell(
              onTap: _busy ? null : () => _toggleGroup(items),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(allOn ? 'Clear' : 'Select all',
                    style: barberText(12, weight: FontWeight.w700,
                        color: _busy ? BarberColors.muted : BarberColors.green)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _serviceTile(CatalogService s, {required bool on, required bool busy, required bool setsPrice}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        checked: on,
        label: '${on ? 'Stop offering' : 'Offer'} ${s.name}, ${s.minutes} minutes, ${formatRupees(s.price)}',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _busy ? null : () => _toggle(s),
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
              decoration: BoxDecoration(
                color: on ? const Color(0xFFF2F8F4) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: on ? BarberColors.green.withValues(alpha: 0.45) : BarberColors.line,
                  width: on ? 1.4 : 1,
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: on ? BarberColors.mint : BarberColors.soft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(_serviceIcons[s.id] ?? Icons.content_cut, size: 20,
                        color: on ? BarberColors.green : BarberColors.muted),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: barberText(14.5, weight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Text.rich (not a Row) so it wraps on narrow screens.
                            Text.rich(
                              TextSpan(children: [
                                const WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Padding(
                                    padding: EdgeInsets.only(right: 3),
                                    child: Icon(Icons.schedule, size: 13, color: BarberColors.muted),
                                  ),
                                ),
                                TextSpan(text: '${s.minutes} min'),
                              ]),
                              style: barberText(12, color: BarberColors.muted),
                            ),
                            if (setsPrice)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: BarberColors.cream,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text('Sets your starting price',
                                    style: barberText(10.5, weight: FontWeight.w700, color: BarberColors.amber)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(formatRupees(s.price),
                      style: barberText(14.5, weight: FontWeight.w800,
                          color: on ? BarberColors.ink : BarberColors.muted)),
                  const SizedBox(width: 12),
                  _checkbox(on, busy),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _checkbox(bool checked, bool busy) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: checked ? BarberColors.green : Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: checked ? BarberColors.green : const Color(0xFF9AA39D), width: 1.5),
      ),
      child: busy
          ? Padding(
              padding: const EdgeInsets.all(5),
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: checked ? Colors.white : BarberColors.green),
            )
          : checked
              ? const Icon(Icons.check, size: 18, color: Colors.white)
              : null,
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
                    Text(shopName, style: barberText(14.5, weight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.place_outlined, size: 13, color: BarberColors.muted),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            address.isEmpty ? 'Add your shop address' : address,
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
              Text('Edit', style: barberText(14, weight: FontWeight.w800, color: BarberColors.green)),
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
    final cheapest = startingPriceFor(offered);
    final shopName = (user?.shopName ?? '').isEmpty ? 'Your shop' : user!.shopName;
    final address = shop?.address ?? user?.address ?? '';

    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 40),
          children: [
            const BarberBrandHeader(),
            const BarberSyncBanner(),
            const BarberHeading(
              eyebrow: 'YOUR BUSINESS',
              title: 'Services',
              copy: 'Choose the services you offer. Customers see them when they book you.',
            ),
            _summary(offered, _listingState(user, shop, shops)),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.lock_outline, size: 14, color: BarberColors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Prices are set by the Super Admin and are the same at every shop.',
                      style: barberText(11.5, color: BarberColors.muted)),
                ),
              ],
            ),
            if (offered.isEmpty) _emptyNote(),

            // The menu, grouped, with a tick box per service.
            for (final (group, items) in _menu) ...[
              _groupHeader(group, items, offered),
              for (final s in items)
                _serviceTile(
                  s,
                  on: offered.contains(s.id),
                  busy: savingIds.contains(s.id),
                  // Mark the service that decides the starting price (only
                  // when the barber offers more than one).
                  setsPrice: offered.length > 1 && offered.contains(s.id) && s.price == cheapest,
                ),
            ],

            // Shop profile (mini-shop)
            const BarberSectionRow('Shop profile'),
            _shopCard(shop, shopName, address),
          ],
        ),
      ),
    );
  }
}
