import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/service_catalog.dart';
import '../../model/customer/customer_booking_selection.dart';
import '../../model/shared/appointment.dart';
import '../../repo/shared/shop_repo.dart';
import '../../widgets/shared/app_logo.dart';
import '../../widgets/shared/primary_button.dart';
import '../../model/shared/shop_model.dart';
import '../../widgets/shared/shop_photo.dart';
import 'customer_booking_time_screen.dart';

class CustomerBookingScreen extends StatefulWidget {
  const CustomerBookingScreen({super.key, this.shop, this.isDemo = false,
    this.previousBarberId, this.previousServiceIds = const [], this.editing});

  // The map and shop details pass a shop. A new booking can start without one.
  final CustomerAppointment? editing;
  final ShopModel? shop;
  final bool isDemo;
  final String? previousBarberId;
  final List<String> previousServiceIds;

  @override
  State<CustomerBookingScreen> createState() => _CustomerBookingScreenState();
}

class _CustomerBookingScreenState extends State<CustomerBookingScreen> {
  late final selection = CustomerBookingSelection(
    preferredBarberId: widget.previousBarberId ?? widget.shop?.placeId,
    sharedOnly: widget.editing != null,
  );
  bool loading = true;
  bool _prefilled = false;
  bool choosingTime = false;
  String? error;
  String? notice;

  @override
  void initState() {
    super.initState();
    loadBarbers();
  }

  // Read the latest public listings, including their current service IDs.
  Future<void> loadBarbers() async {
    if (choosingTime) return;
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
      setState(() {
        notice = selection.replaceShops(shops);
        if (!_prefilled && widget.previousServiceIds.isNotEmpty) {
          _prefilled = true;
          final repeatNotice = selection.prefillServices(widget.previousServiceIds);
          notice = [?notice, ?repeatNotice].join(' ');
          if (notice!.isEmpty) {
            notice = widget.shop != null && widget.previousBarberId == null
                ? 'Services selected. Review the current price and choose an available time.'
                : 'Previous services selected. Review the current price and choose a new time.';
          }
        }
      });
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

  // "30 min", or "30 min – 45 min" when salons take different times.
  String minutesLabel((int, int) range) {
    final (shortest, longest) = range;
    return shortest == longest ? durationLabel(shortest) : '${durationLabel(shortest)} – ${durationLabel(longest)}';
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

  // Use the same icon for each service wherever it appears in this menu.
  IconData serviceIcon(String id) {
    switch (id) {
      case 'haircut':
        return Icons.content_cut;
      case 'beard':
      case 'shaving':
        return Icons.face_outlined;
      case 'facial_wash':
      case 'hair_wash':
        return Icons.water_drop_outlined;
      case 'colouring':
        return Icons.palette_outlined;
      case 'styling':
        return Icons.brush_outlined;
      default:
        return Icons.spa_outlined;
    }
  }

  // Only allow combinations that can be performed by a single barber.
  Widget serviceCard(CatalogService service) {
    final selected = selection.serviceIds.contains(service.id);
    final blocked = selection.blockedReason(service.id);
    final enabled = blocked == null;
    final radius = BorderRadius.circular(18);
    final iconColor = enabled ? AppColors.primary : AppColors.secondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selected
                  ? const [Color(0xFFF6FAF7), Color(0xFFDCEBE1)]
                  : [AppColors.surface, enabled ? AppColors.selected : AppColors.muted],
            ),
            borderRadius: radius,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: CheckboxListTile(
            value: selected,
            selected: selected,
            onChanged: enabled
                ? (_) => setState(() => selection.toggleService(service.id))
                : null,
            activeColor: AppColors.primary,
            checkColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: radius),
            checkboxShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            controlAffinity: ListTileControlAffinity.trailing,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            secondary: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.avatar,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white),
              ),
              child: Icon(serviceIcon(service.id),
                  color: selected ? Colors.white : iconColor, size: 20),
            ),
            title: Text(
              service.name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: enabled ? AppColors.text : AppColors.secondary,
              ),
            ),
            subtitle: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 3,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // The chosen salon's price, or "From" the cheapest salon.
                    Text(selection.servicePriceVaries(service)
                        ? 'From ${formatRupees(selection.servicePrice(service))}'
                        : formatRupees(selection.servicePrice(service)),
                        style: TextStyle(fontSize: 13,
                            color: iconColor, fontWeight: FontWeight.w600)),
                    Text(minutesLabel(selection.serviceMinutes(service)),
                        style: const TextStyle(fontSize: 12,
                            color: AppColors.secondary)),
                  ],
                ),
                if (!enabled) ...[
                  const SizedBox(height: 4),
                  Text(blocked,
                      style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
                ],
              ],
            ),
            isThreeLine: !enabled,
          ),
        ),
      ),
    );
  }

  Widget skeletonBlock(double height, {double? width}) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget loadingMenu() {
    return Semantics(
      label: 'Loading barber and service options',
      child: ExcludeSemantics(
        child: Column(
          children: [
            for (int i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: panel(
                  child: Shimmer.fromColors(
                    baseColor: Colors.grey.shade300,
                    highlightColor: Colors.grey.shade100,
                    child: Row(
                      children: [
                        skeletonBlock(i == 0 ? 48 : 38, width: i == 0 ? 48 : 38),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              skeletonBlock(12),
                              const SizedBox(height: 8),
                              FractionallySizedBox(
                                widthFactor: 0.65,
                                child: skeletonBlock(10),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        skeletonBlock(22, width: 22),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Move to step two without saving an appointment or blocking a slot.
  Future<void> chooseTime() async {
    if (choosingTime || loading || widget.isDemo || error != null ||
        !selection.canContinue) {
      return;
    }
    setState(() => choosingTime = true);
    try {
      final confirmed = await Navigator.push<bool>(context, MaterialPageRoute(
        builder: (_) => CustomerBookingTimeScreen(
          barbers: List.of(selection.candidateBarbers),
          serviceIds: List.of(selection.serviceIds),
          totalMinutes: selection.totalMinutes,
          totalPrice: selection.totalPrice,
          editing: widget.editing,
        ),
      ));
      if (!mounted) return;
      if (confirmed == true) {
        Navigator.pop(context, true);
        return;
      }
    } finally {
      if (mounted) setState(() => choosingTime = false);
    }
    if (mounted) await loadBarbers();
  }

  Widget bookingSummary() {
    final ready = !widget.isDemo && !choosingTime && !loading && error == null && selection.canContinue;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.surface, AppColors.selected],
          ),
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 6,
                children: [
                  Text(
                    '${selection.serviceIds.length} selected · ${minutesLabel(selection.totalMinutesRange)}',
                    style: const TextStyle(color: AppColors.secondary, fontSize: 13),
                  ),
                  Text(selection.totalPriceVaries
                      ? 'From ${formatRupees(selection.totalPrice)}'
                      : formatRupees(selection.totalPrice), style: const TextStyle(
                      fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PrimaryButton(label: 'Choose date & time', icon: Icons.arrow_forward_rounded,
                onPressed: ready ? chooseTime : null),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canChooseSalonMenu = !selection.sharedOnly &&
        selection.selectedBarber == null &&
        selection.matchingBarbers.any((shop) => shop.offeredServices.any(
                (service) => isOwnService(service.id)));
    final media = MediaQuery.of(context);
    final scrollActions = media.viewInsets.bottom > 0 ||
        media.size.height - media.padding.vertical < 520 ||
        media.textScaler.scale(14) > 20;
    return PopScope(
      canPop: selection.serviceIds.isEmpty,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || selection.serviceIds.isEmpty) return;
        final names = selection.selectedServices.map((service) => service.name).join(', ');
        final leave = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: const Text('Discard your selection?'),
            content: SingleChildScrollView(child: Text(
              '${selection.selectedBarber?.name ?? "Any available barber"}\n'
                  '$names\n${minutesLabel(selection.totalMinutesRange)}\n\n'
                  'Your unsaved selections will be lost.',
            )),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialog, false),
                  child: const Text('Keep editing')),
              TextButton(onPressed: () => Navigator.pop(dialog, true),
                  child: const Text('Discard', style: TextStyle(color: AppColors.danger))),
            ],
          ),
        );
        if (!context.mounted || leave != true) {
          return;
        }
        Navigator.pop(context);
      },
      child: Scaffold(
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
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                loadingMenu()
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
                const Text('Select one or more. Prices are set by each salon.',
                    style: TextStyle(fontSize: 13, color: AppColors.secondary)),
                const SizedBox(height: 12),
                if (canChooseSalonMenu)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: chooseBarber,
                      icon: const Icon(Icons.storefront_outlined),
                      label: const Text('Choose a salon to see its own services'),
                    ),
                  ),
                if (selection.availableServices.isEmpty && !canChooseSalonMenu)
                  panel(child: Text(selection.sharedOnly
                      ? 'Choose a salon offering shared services for this edit.'
                      : 'No published services are available right now. Refresh to try again.',
                      style: const TextStyle(color: AppColors.secondary))),
                for (final service in selection.availableServices) serviceCard(service),
                const SizedBox(height: 10),
                const Text('Available times depend on the selected barber’s saved schedule.',
                    style: TextStyle(fontSize: 12, color: AppColors.secondary)),
              ],
              if (scrollActions) bookingSummary(),
            ],
          ),
        ),
        bottomNavigationBar: scrollActions ? null : bookingSummary(),
      ),
    );
  }
}