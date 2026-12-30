// Used by Customer · Bookings · Choose Services.
// Collects the shop and services before opening Booking Time.
// Lets the customer choose a shop and services before choosing a time.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../utils/customer/booking/customer_booking_labels.dart';
import '../../../widgets/customer/booking/customer_booking_service_widgets.dart';
import '../../../widgets/customer/booking/customer_booking_barber_picker.dart';
import '../../../widgets/customer/booking/customer_booking_shimmer.dart';
import '../../../widgets/customer/booking/customer_booking_layout.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/service_catalog.dart';
import '../../../model/customer_booking_selection.dart';
import '../../../model/appointment.dart';
import '../../../repo/shop_repo.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../model/shop_model.dart';
import 'customer_booking_time_screen.dart';

class CustomerBookingServiceScreen extends StatefulWidget {
  const CustomerBookingServiceScreen({super.key, this.shop, this.isDemo = false,
    this.previousBarberId, this.previousServiceIds = const [], this.editing});

  // The map and shop details pass a shop. A new booking can start without one.
  // An existing appointment lets this screen reuse the form for rescheduling.
  final CustomerAppointment? editing;
  final ShopModel? shop;
  final bool isDemo;
  final String? previousBarberId;
  final List<String> previousServiceIds;

  @override
  State<CustomerBookingServiceScreen> createState() => _CustomerBookingServiceScreenState();
}

class _CustomerBookingServiceScreenState extends State<CustomerBookingServiceScreen> {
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
    // Set up the initial data or controller when this screen opens.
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
      // The screen may have closed while waiting for an async request.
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

  // The picker never removes selected services silently when changing barber.
  Future<void> chooseBarber() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      showDragHandle: true,
      // Reuse CustomerBookingBarberPicker from customer_booking_barber_picker.dart.
      builder: (_) => CustomerBookingBarberPicker(selection: selection),
    );
    if (!mounted || id == null) return;
    setState(() => selection.selectBarber(id.isEmpty ? null : id));
  }

  // Move to step two without saving an appointment or blocking a slot.
  // Pass the selected services together so Booking Time can check their combined duration.
  Future<void> chooseTime() async {
    if (choosingTime || loading || widget.isDemo || error != null ||
        !selection.canContinue) {
      return;
    }
    setState(() => choosingTime = true);
    try {
      final confirmed = await Navigator.push<bool>(context, MaterialPageRoute(
        // Reuse CustomerBookingTimeScreen from customer_booking_time_screen.dart.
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

  @override
  Widget build(BuildContext context) {
    final canChooseSalonMenu = !selection.sharedOnly &&
        selection.selectedBarber == null &&
        selection.matchingBarbers.any((shop) => shop.offeredServices.any(
                (service) => isOwnService(service.id)));
    final scrollActions = customerBookingScrollActions(context);
    final ready = !widget.isDemo && !choosingTime && !loading &&
        error == null && selection.canContinue;
    // Reuse CustomerBookingServiceSummary from customer_booking_service_widgets.dart.
    final actions = CustomerBookingServiceSummary(
      selection: selection, onContinue: ready ? chooseTime : null,
    );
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
        // Reuse CustomerPageBody from customer_page_header.dart.
        body: CustomerPageBody(
          // Reuse CustomerPageHeader from customer_page_header.dart.
          header: CustomerPageHeader(
            title: 'Book appointment',
            eyebrow: 'STEP 1 OF 3',
            showBack: true,
            onBack: () => Navigator.maybePop(context),
            // Reuse CustomerHeaderButton from customer_page_header.dart.
            action: CustomerHeaderButton(
              icon: Icons.refresh_rounded,
              tooltip: 'Refresh barbers',
              onPressed: loading ? null : loadBarbers,
            ),
          ),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              const Text('Choose your barber and the services you need.',
                  style: TextStyle(fontSize: 13, color: AppColors.secondary)),
              const SizedBox(height: 22),
              if (widget.isDemo) const Text('Demo selection only. No booking will be saved.'),
              if (loading)
                // Reuse CustomerBookingShimmer from customer_booking_shimmer.dart.
                const CustomerBookingShimmer(services: true)
              else if (error != null) ...[
                Text(error!, style: const TextStyle(color: AppColors.secondary)),
                TextButton(onPressed: loadBarbers, child: const Text('Retry')),
              ] else ...[
                if (notice != null) ...[
                  Text(notice!, style: const TextStyle(color: AppColors.secondary, fontSize: 13)),
                  const SizedBox(height: 12),
                ],
                // Reuse CustomerBookingHeading from customer_booking_layout.dart.
                const CustomerBookingHeading(text: 'Choose a barber'),
                const SizedBox(height: 10),
                // Reuse CustomerBookingBarberCard from customer_booking_barber_picker.dart.
                CustomerBookingBarberCard(selection: selection, onChooseBarber: chooseBarber),
                const SizedBox(height: 20),
                Row(children: [
                  const Expanded(child: CustomerBookingHeading(text: 'Choose services')),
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
                  // Reuse CustomerBookingPanel from customer_booking_layout.dart.
                  CustomerBookingPanel(child: Text(selection.sharedOnly
                      ? 'Choose a salon offering shared services for this edit.'
                      : 'No published services are available right now. Refresh to try again.',
                      style: const TextStyle(color: AppColors.secondary))),
                for (final service in selection.availableServices) CustomerBookingServiceCard(
                  selection: selection, service: service,
                  onToggle: () => setState(() => selection.toggleService(service.id)),
                ),
                const SizedBox(height: 10),
                const Text('Available times depend on the selected barber’s saved schedule.',
                    style: TextStyle(fontSize: 12, color: AppColors.secondary)),
              ],
              if (scrollActions) actions,
            ],
          ),
        ),
        bottomNavigationBar: scrollActions ? null : actions,
      ),
    );
  }
}
