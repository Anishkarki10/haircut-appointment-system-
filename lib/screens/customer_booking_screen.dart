import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../constants/service_catalog.dart';
import '../model/customer_booking_selection.dart';
import '../repo/shop_repo.dart';
import '../widgets/app_logo.dart';
import '../widgets/primary_button.dart';
import '../widgets/shop_model.dart';
import '../widgets/shop_photo.dart';

class CustomerBookingScreen extends StatefulWidget {
  const CustomerBookingScreen({super.key, this.shop, this.isDemo = false});

  // The map and shop details pass a shop. A new booking can start without one.
  final ShopModel? shop;
  final bool isDemo;

  @override
  State<CustomerBookingScreen> createState() => _CustomerBookingScreenState();
}

class _CustomerBookingScreenState extends State<CustomerBookingScreen> {
  late final selection = CustomerBookingSelection(
    preferredBarberId: widget.shop?.placeId,
  );
  bool loading = true;
  String? error;
  String? notice;

  @override
  void initState() {
    super.initState();
    loadBarbers();
  }

  // Read the latest public listings, including their current service IDs.
  Future<void> loadBarbers() async {
    setState(() {
      loading = true;
      error = null;
      notice = null;
    });
    try {
      final List<ShopModel> shops;
      if (widget.isDemo) {
        shops = [if (widget.shop != null) widget.shop!];
      } else {
        shops = await context.read<ShopRepo>().getShops();
      }
      if (!mounted) return;
      setState(() => notice = selection.replaceShops(shops));
    } catch (e) {
      debugPrint('Booking listings: $e');
      if (mounted) {
        setState(() => error = 'Could not load the barber listings. Please retry.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String barberLabel(ShopModel barber) {
    return barber.barberName.trim().isEmpty ? barber.name : barber.barberName;
  }

  String durationLabel(int minutes) {
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final remainder = minutes % 60;
    return remainder == 0 ? '$hours hr' : '$hours hr $remainder min';
  }

  Widget panel({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x0B235F46), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: child,
    );
  }

  Widget heading(String text) => Text(text, style: const TextStyle(
    fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text,
  ));

  Widget shopImage(ShopModel shop, double size) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(width: size, height: size, child: ShopPhoto(shop: shop)),
  );

  // The picker never removes selected services silently when changing barber.
  Future<void> chooseBarber() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.62,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            children: [
              heading('Choose a barber'),
              const SizedBox(height: 6),
              const Text('Only barbers offering all your selected services can be chosen.',
                  style: TextStyle(fontSize: 13, color: AppColors.secondary)),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.groups_outlined, color: AppColors.primary),
                title: const Text('Any available barber'),
                subtitle: const Text('Find a suitable barber when choosing a time'),
                trailing: Icon(selection.barberId == null
                    ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: AppColors.primary),
                onTap: () => Navigator.pop(sheetContext, ''),
              ),
              const Divider(color: AppColors.border),
              for (final barber in selection.barbers)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  enabled: selection.offersSelection(barber),
                  leading: shopImage(barber, 44),
                  title: Text(barberLabel(barber)),
                  subtitle: Text(selection.offersSelection(barber)
                      ? '${barber.name} · ${barber.address}'
                      : 'Does not offer all selected services'),
                  trailing: Icon(selection.barberId == barber.placeId
                      ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: selection.offersSelection(barber)
                          ? AppColors.primary : AppColors.disabled),
                  onTap: selection.offersSelection(barber)
                      ? () => Navigator.pop(sheetContext, barber.placeId) : null,
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || id == null) return;
    setState(() => selection.selectBarber(id.isEmpty ? null : id));
  }

  Widget barberCard() {
    final barber = selection.selectedBarber;
    return panel(child: Row(
      children: [
        if (barber != null) shopImage(barber, 58) else Container(
          width: 58, height: 58,
          decoration: BoxDecoration(color: AppColors.selected,
              borderRadius: BorderRadius.circular(16)),
          child: const Icon(Icons.groups_outlined, color: AppColors.primary, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(barber == null ? 'Any available barber' : barberLabel(barber),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                    color: AppColors.text)),
            const SizedBox(height: 4),
            Text(barber == null
                ? '${selection.candidateBarbers.length} matching listings'
                : '${barber.name} · ${barber.address}',
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
          ],
        )),
        TextButton(onPressed: selection.barbers.isEmpty ? null : chooseBarber,
            child: const Text('Change')),
      ],
    ));
  }

  // Only allow combinations that can be performed by a single barber.
  Widget serviceCard(CatalogService service) {
    final selected = selection.serviceIds.contains(service.id);
    final enabled = selection.canToggleService(service.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.selected : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: CheckboxListTile(
          value: selected,
          onChanged: enabled ? (_) => setState(() => selection.toggleService(service.id)) : null,
          activeColor: AppColors.primary,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          title: Text(service.name, style: const TextStyle(fontSize: 14,
              fontWeight: FontWeight.w600, color: AppColors.text)),
          subtitle: Text(enabled
              ? '${service.minutes} min  ·  ${formatRupees(service.price)}'
              : '${service.minutes} min  ·  ${formatRupees(service.price)}\nNo barber offers this combination',
              style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
          isThreeLine: !enabled,
        ),
      ),
    );
  }

  // US22 ends at the selection review. No booking or slot is written yet.
  void reviewSelection() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading('Your selection'),
              const SizedBox(height: 12),
              Text(selection.selectedBarber == null
                  ? 'Any available barber · ${selection.candidateBarbers.length} matching listings'
                  : '${barberLabel(selection.selectedBarber!)} · ${selection.selectedBarber!.name}',
                  style: const TextStyle(color: AppColors.secondary)),
              const SizedBox(height: 12),
              for (final service in selection.selectedServices)
                ListTile(
                  dense: true, contentPadding: EdgeInsets.zero,
                  title: Text(service.name),
                  subtitle: Text('${service.minutes} min'),
                  trailing: Text(formatRupees(service.price)),
                ),
              const Divider(color: AppColors.border),
              Row(children: [
                Expanded(child: Text('Total · ${durationLabel(selection.totalMinutes)}')),
                Text(formatRupees(selection.totalPrice), style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ]),
              const SizedBox(height: 14),
              const Text('Date and time selection will be connected next. No appointment has been reserved.',
                  style: TextStyle(color: AppColors.secondary, fontSize: 13)),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Done', onPressed: () => Navigator.pop(sheetContext)),
            ],
          ),
        ),
      ),
    );
  }

  Widget bookingSummary() {
    final ready = !loading && error == null && selection.canContinue;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        decoration: const BoxDecoration(color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(child: Text(
                '${selection.serviceIds.length} selected · ${durationLabel(selection.totalMinutes)}',
                style: const TextStyle(color: AppColors.secondary, fontSize: 13),
              )),
              Text(formatRupees(selection.totalPrice), style: const TextStyle(
                  fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.text)),
            ]),
            const SizedBox(height: 10),
            PrimaryButton(label: 'Review selection', icon: Icons.arrow_forward_rounded,
                onPressed: ready ? reviewSelection : null),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.text,
        centerTitle: true,
        title: const AppLogo(size: 34, showText: false),
        actions: [IconButton(tooltip: 'Refresh barbers', onPressed: loading ? null : loadBarbers,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary))],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [AppColors.selected, AppColors.background, AppColors.background],
          stops: [0, 0.48, 1],
        )),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            const Text('STEP 1 OF 3', style: TextStyle(color: AppColors.primary,
                fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.4)),
            const SizedBox(height: 8),
            const Text('Book appointment', style: TextStyle(fontSize: 26,
                fontWeight: FontWeight.w700, color: AppColors.text, letterSpacing: -0.6)),
            const SizedBox(height: 6),
            const Text('Choose your barber and the services you need.',
                style: TextStyle(fontSize: 13, color: AppColors.secondary)),
            const SizedBox(height: 22),
            if (widget.isDemo) const Text('Demo selection only. No booking will be saved.'),
            if (loading)
              const Center(child: CircularProgressIndicator(color: AppColors.primary))
            else if (error != null) ...[
              Text(error!, style: const TextStyle(color: AppColors.secondary)),
              TextButton(onPressed: loadBarbers, child: const Text('Retry')),
            ] else ...[
              if (notice != null) ...[
                Text(notice!, style: const TextStyle(color: AppColors.secondary, fontSize: 13)),
                const SizedBox(height: 12),
              ],
              heading('Choose a barber'),
              const SizedBox(height: 10),
              barberCard(),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: heading('Choose services')),
                if (selection.serviceIds.isNotEmpty)
                  TextButton(onPressed: () => setState(selection.clearServices), child: const Text('Clear')),
              ]),
              const SizedBox(height: 6),
              const Text('Select one or more. Prices come from the shared catalog.',
                  style: TextStyle(fontSize: 13, color: AppColors.secondary)),
              const SizedBox(height: 12),
              if (selection.availableServices.isEmpty)
                panel(child: const Text('No published services are available right now. Refresh to try again.',
                    style: TextStyle(color: AppColors.secondary))),
              for (final service in selection.availableServices) serviceCard(service),
              const SizedBox(height: 10),
              const Text('Actual appointment times are checked in the next booking step.',
                  style: TextStyle(fontSize: 12, color: AppColors.secondary)),
            ],
          ],
        ),
      ),
      bottomNavigationBar: bookingSummary(),
    );
  }
}
