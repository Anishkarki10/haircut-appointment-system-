import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../constants/service_catalog.dart';
import '../viewmodel/shop_view_model.dart';
import '../viewmodel/user_view_model.dart';
import '../widgets/app_message.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_heading.dart';
import '../widgets/shop_photo.dart';
import '../widgets/barber_sync_banner.dart';
import '../widgets/barber_toast.dart';
import 'barber_shop_location_screen.dart';

/// Services tab: the barber ticks which services from the shared menu they
/// offer. Prices come from the Super Admin's menu ([serviceCatalog]).
class BarberEditServicesScreen extends StatefulWidget {
  const BarberEditServicesScreen({super.key});

  @override
  State<BarberEditServicesScreen> createState() => _BarberEditServicesScreenState();
}

class _BarberEditServicesScreenState extends State<BarberEditServicesScreen> {
  // Service being saved, so its box shows progress and can't be tapped twice.
  String? savingId;
  bool syncing = false;

  @override
  void initState() {
    super.initState();
    // Load the published listing so the Shop profile card shows its address.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = context.read<UserViewModel>().users?.id;
      final shops = context.read<ShopViewModel>();
      if (id != null && !shops.myShopLoaded) shops.loadMyShop(id);
    });
  }

  Future<void> _toggle(CatalogService service) async {
    final vm = context.read<UserViewModel>();
    final user = vm.users;
    if (user == null || vm.loading || savingId != null || syncing) return;

    // Only ids from the shared catalog are kept, so an old or unknown id
    // can't block the save (the rules reject ids outside the catalog).
    final known = {for (final s in serviceCatalog) s.id};
    final current = [for (final id in user.services) if (known.contains(id)) id];
    final offered = current.contains(service.id);
    final updated = user.copyWith(
      services: offered
          ? [for (final id in current) if (id != service.id) id]
          : [...current, service.id],
    );

    setState(() => savingId = service.id);
    try {
      final ok = await vm.editProfile(user.id, updated);
      if (!mounted) return;
      if (!ok) {
        showBarberToast(context, AppMessage.friendlyError(vm.error));
        return;
      }
      // Keep the checkbox busy until the public listing has also synced.
      final synced = await context.read<ShopViewModel>().syncProfile(updated);
      if (!mounted) return;
      if (!synced) {
        showBarberToast(context, 'Saved to profile, but the listing did not update. Tap Sync services.');
      }
    } finally {
      if (mounted) setState(() => savingId = null);
    }
  }

  // Repair older listings without moving their pin or replacing their photo.
  Future<void> _syncServices() async {
    final user = context.read<UserViewModel>().users;
    final shops = context.read<ShopViewModel>();
    if (user == null || syncing || savingId != null || shops.loading) return;
    setState(() => syncing = true);
    try {
      final ok = await shops.syncProfile(user);
      if (!mounted) return;
      if (!ok) {
        debugPrint('Shop service sync: ${shops.syncError}');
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
        showBarberToast(context, 'Published ${shops.myShop!.services.length} services.');
      }
    } finally {
      if (mounted) setState(() => syncing = false);
    }
  }

  Future<void> _editShop() async {
    if (syncing || savingId != null) return;
    final user = context.read<UserViewModel>().users;
    if (user == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => BarberShopLocationScreen(barber: user)),
    );
    if (saved == true && mounted) showBarberToast(context, 'Shop details saved');
  }

  Widget _checkbox(bool checked, bool busy) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: checked ? BarberColors.green : Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: checked ? BarberColors.green : const Color(0xFF9AA39D), width: 1.5),
      ),
      child: busy
          ? const Padding(
        padding: EdgeInsets.all(5),
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
      )
          : checked
          ? const Icon(Icons.check, size: 20, color: Colors.white)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserViewModel>().users;
    final offered = user?.services ?? const <String>[];
    final shop = context.watch<ShopViewModel>().myShop;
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
              copy: 'Choose the services you offer. Prices are set by the Super Admin.',
            ),

            // Service menu with a tick box per service
            for (final s in serviceCatalog)
              InkWell(
                onTap: () => _toggle(s),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: BarberColors.line))),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.name, style: barberText(14.5, weight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text('${s.minutes} min', style: barberText(12, color: BarberColors.muted)),
                          ],
                        ),
                      ),
                      Text(formatRupees(s.price), style: barberText(14.5, weight: FontWeight.w800)),
                      const SizedBox(width: 10),
                      Semantics(
                        checked: offered.contains(s.id),
                        label: 'Offer ${s.name}',
                        child: _checkbox(offered.contains(s.id), savingId == s.id),
                      ),
                    ],
                  ),
                ),
              ),
            if (offered.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('Tick at least one service so customers can book you.',
                    style: barberText(12, color: BarberColors.amber)),
              ),

            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: syncing || savingId != null ? null : _syncServices,
              icon: const Icon(Icons.sync),
              label: Text(syncing ? 'Syncing...' : 'Sync services to customer listing'),
            ),

            // Shop profile (mini-shop)
            const BarberSectionRow('Shop profile'),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: BarberColors.line),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  // Show the same photo customers will see.
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(width: 56, height: 52,
                        child: shop == null
                            ? const Icon(Icons.storefront_outlined)
                            : ShopPhoto(shop: shop)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(shopName, style: barberText(14, weight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(
                          address.isEmpty ? 'Add your shop address' : address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: barberText(12, color: BarberColors.muted),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _editShop,
                    child: Text('Edit', style: barberText(14, weight: FontWeight.w800, color: BarberColors.green)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
