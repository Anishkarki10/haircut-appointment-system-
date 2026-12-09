import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../constants/service_catalog.dart';
import '../viewmodel/shop_view_model.dart';
import '../viewmodel/user_view_model.dart';
import '../widgets/app_message.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_image_slot.dart';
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

  Future<void> _toggle(CatalogService service) async {
    final vm = context.read<UserViewModel>();
    final user = vm.users;
    if (user == null || vm.loading || savingId != null) return;

    final offered = user.services.contains(service.id);
    final updated = user.copyWith(
      services: offered
          ? [for (final id in user.services) if (id != service.id) id]
          : [...user.services, service.id],
    );

    setState(() => savingId = service.id);
    final ok = await vm.editProfile(user.id, updated);
    if (!mounted) return;
    setState(() => savingId = null);
    if (!ok) {
      showBarberToast(context, AppMessage.friendlyError(vm.error));
      return;
    }
    // Keep the starting price on the customer map up to date.
    context.read<ShopViewModel>().syncProfile(updated);
  }

  Future<void> _editShop() async {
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
                  // Shop photo uploads are not built yet.
                  const BarberImageSlot(assetPath: null, width: 56, height: 52),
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
