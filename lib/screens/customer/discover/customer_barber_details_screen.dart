// Used by Customer · Discover · Shop Details.
// Shows services, reviews and photos before the customer starts a booking.
// Customer-facing shop details, using the same palette and photo as Discover.
// Shows the shop information, reviews, opening hours and booking options.
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../model/barber_schedule_model.dart';
import '../../../model/booking_slot.dart';
import '../../../repo/availability_repo.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../constants/app_colors.dart';
import '../../../constants/service_catalog.dart';
import '../booking/customer_booking_service_screen.dart';
import '../../../widgets/shared/shop_photo_slider.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/shared/app_message.dart';
import '../../../model/shop_model.dart';
import '../../../widgets/shared/review_widgets.dart';

class BarberDetailsScreen extends StatefulWidget {
  const BarberDetailsScreen({
    super.key,
    required this.shop,
    this.onFavouriteTap,
  });

  final ShopModel shop;
  final VoidCallback? onFavouriteTap;

  @override
  State<BarberDetailsScreen> createState() =>
      _BarberDetailsScreenState();
}

class _BarberDetailsScreenState
    extends State<BarberDetailsScreen> {
  ShopModel get shop => widget.shop;
  String get addressLabel => shop.address.trim().isEmpty
      ? 'Address not listed' : shop.address;

  late final _schedule = CustomerAvailabilityRepo().watchSchedule(shop.placeId);

  final _services = <String>{};

  // Converts the opening hour in minutes to a readable time.
  String clock(int minutes) {
    if (minutes == 1440) return 'Midnight';

    final hour = minutes ~/ 60;

    return '${hour % 12 == 0 ? 12 : hour % 12}:${(minutes % 60).toString().padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';
  }

  // Show today's closures before the normal weekly opening hours.
  String hoursLabel(BarberScheduleModel schedule, String day,
      DateTime today, String todayKey) {
    if (day == todayKey && (schedule.isDayOff(today) || schedule.barbersOn(today) == 0)) {
      return 'Closed today';
    }
    final hours = schedule.weeklyHours[day];
    if (hours == null) return 'Closed';
    return '${clock(hours.open)} – ${clock(hours.close)}';
  }

  // Listens to the saved schedule and displays the weekly opening hours.
  Widget openingHours() =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _schedule,
        builder: (context, snapshot) {
          // Handle a failed request separately from an empty result.
          if (snapshot.hasError) {
            return const Text('Opening hours unavailable.');
          }

          if (!snapshot.hasData) {
            return const LinearProgressIndicator();
          }

          final doc = snapshot.data!;
          final data = doc.data();

          if (data == null || data['weeklyHours'] is! Map) {
            return Text(
              doc.metadata.isFromCache
                  ? 'Connect to confirm opening hours.'
                  : 'Opening hours not published.',
            );
          }

          final schedule =
          BarberScheduleModel.fromMap(shop.placeId, data);

          final today = DateTime.now().toUtc().add(nepalOffset);
          final todayKey = BarberScheduleModel.keyForDate(today);

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: surfaceDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.metadata.isFromCache
                      ? 'Saved weekly hours · Nepal time'
                      : 'Weekly hours · Nepal time',
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                for (final day in BarberScheduleModel.weekdayKeys)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 5,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${BarberScheduleModel.weekdayNames[day]}${day == todayKey ? ' (today)' : ''}',
                            style: TextStyle(
                              fontWeight: day == todayKey
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                        Text(
                          hoursLabel(schedule, day, today, todayKey),
                          style: const TextStyle(
                            color: AppColors.secondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                const Text(
                  'Breaks, days off and reserved chairs can affect availability. Choose a booking time to confirm.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          );
        },
      );

  // Copies the shop details and map link to the clipboard.
  Future<void> copyShop() async {
    await Clipboard.setData(
      ClipboardData(
        text:
        '${shop.name}\n${shop.address}\n${shop.phone.isEmpty ? '' : '${shop.phoneLabel}\n'}https://www.google.com/maps/search/?api=1&query=${shop.latitude},${shop.longitude}',
      ),
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Shop details copied'),
        ),
      );
    }
  }

  // US96: call the salon's public number. If no phone app opens, copy it.
  Future<void> callShop() async {
    final uri = Uri(scheme: 'tel', path: shop.phone);
    try {
      if (await launchUrl(uri)) return;
    } catch (_) {
      // Fall back to copying the number below.
    }

    await Clipboard.setData(ClipboardData(text: shop.phone));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open the phone app. ${shop.phoneLabel} copied.'),
        ),
      );
    }
  }

  // Keep the saved heart in sync with the Discover screen.
  void toggleFavourite() {
    if (widget.onFavouriteTap != null) {
      widget.onFavouriteTap!();
    } else {
      shop.isFavourite = !shop.isFavourite;
    }

    setState(() {});
  }

  // Opens the directions link for the selected shop.
  Future<void> openDirections() async {
    final lat = shop.latitude;
    final lng = shop.longitude;

    if (!lat.isFinite ||
        !lng.isFinite ||
        lat.abs() > 90 ||
        lng.abs() > 180 ||
        (lat == 0 && lng == 0)) {
      // Use the shared AppMessage helper from app_message.dart.
      AppMessage.show(
        context,
        title: 'Location unavailable',
        message: 'This shop has not published a valid location.',
      );
      return;
    }

    final uri = Uri.https(
      'www.google.com',
      '/maps/dir/',
      {
        'api': '1',
        'destination': '$lat,$lng',
      },
    );

    try {
      if (await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // Show a friendly recovery message.
    }

    if (mounted) {
      AppMessage.show(
        context,
        title: 'Unable to open directions',
        message: 'Open your maps app and search for the shop address.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final shortScreen =
        MediaQuery.sizeOf(context).height < 520 ||
            MediaQuery.textScalerOf(context).scale(14) > 20;

    return Scaffold(
      backgroundColor: AppColors.background,
      // Reuse CustomerPageBody from customer_page_header.dart.
      body: CustomerPageBody(
        // Reuse CustomerPageHeader from customer_page_header.dart.
        header: CustomerPageHeader(
          title: 'Shop details',
          showBack: true,
          onBack: () => Navigator.maybePop(context),
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              photoSection(),
              const SizedBox(height: 20),
              shopInformation(),
              const SizedBox(height: 24),
              servicesSection(),
              const SizedBox(height: 24),
              locationSection(),
              const SizedBox(height: 24),
              sectionTitle('Opening hours'),
              const SizedBox(height: 8),
              openingHours(),
              const SizedBox(height: 24),
              sectionTitle('Reviews'),
              const SizedBox(height: 8),
              // Reuse ShopReviewsSection from review_widgets.dart.
              ShopReviewsSection(
                barberId: shop.placeId,
              ),
              if (shortScreen) bookingBar(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: shortScreen ? null : bookingBar(),
    );
  }

  // US33/US50: the cover and extra photos as slides. Tap one to see it
  // full screen and keep swiping there.
  Widget photoSection() {
    // Reuse ShopPhotoSlider from shop_photo_slider.dart.
    return ShopPhotoSlider(
      shop: shop,
      height: 300,
      topRight: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 12,
            sigmaY: 12,
          ),
          child: Material(
            color: Colors.white.withValues(alpha: 0.85),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: shop.isFavourite
                  ? 'Remove favourite'
                  : 'Add favourite',
              onPressed: toggleFavourite,
              icon: Icon(
                shop.isFavourite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: shop.isFavourite
                    ? AppColors.danger
                    : AppColors.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Displays the shop name, address, price, rating and booking status.
  Widget shopInformation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          shop.name,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -1,
            height: 1.18,
          ),
        ),
        const SizedBox(height: 9),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 17,
              color: AppColors.primary,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                addressLabel,
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        // US96: the salon's public number, if it shares one.
        if (shop.phone.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.call_outlined,
                size: 17,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
              Text(
                shop.phoneLabel,
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            infoChipBox(ShopRatingRow(barberId: shop.placeId)),
            infoChip(
              Icons.content_cut_rounded,
              shop.priceLabel,
            ),
            infoChip(
              shop.acceptingClients
                  ? Icons.check_circle_outline
                  : Icons.pause_circle_outline,
              shop.acceptingClients
                  ? 'Accepting bookings'
                  : 'Not accepting bookings',
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            // US96: only when the salon shares a number.
            if (shop.phone.isNotEmpty)
              OutlinedButton.icon(
                onPressed: callShop,
                icon: const Icon(Icons.call_outlined),
                label: const Text('Call'),
              ),
            OutlinedButton.icon(
              onPressed: openDirections,
              icon: const Icon(Icons.directions_outlined),
              label: const Text('Directions'),
            ),
            OutlinedButton.icon(
              onPressed: copyShop,
              icon: const Icon(Icons.copy_outlined),
              label: const Text('Copy details'),
            ),
          ],
        ),
      ],
    );
  }

  // All shop information chips use the same padding and border.
  Widget infoChipBox(Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.selected,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  // Displays an icon and label using the shared chip container.
  Widget infoChip(IconData icon, String label) {
    return infoChipBox(
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: AppColors.primary,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Displays the services available at this shop.
  Widget servicesSection() {
    final services = shop.offeredServices;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: sectionTitle('Services'),
            ),
            Text(
              '${services.length} offered',
              style: const TextStyle(
                color: AppColors.secondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Select services to start your booking, or choose them on the next screen.',
          style: TextStyle(
            color: AppColors.secondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 4,
          ),
          decoration: surfaceDecoration(),
          child: services.isEmpty
              ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text(
              'This shop has not published any services yet.',
              style: TextStyle(
                color: AppColors.secondary,
                fontSize: 13,
              ),
            ),
          )
              : Column(
            children: [
              for (int i = 0; i < services.length; i++) ...[
                serviceTile(services[i]),
                if (i < services.length - 1)
                  const Divider(
                    color: AppColors.border,
                    height: 1,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // Tick a service, unless it would make the booking too big.
  // Keep the selected services ready for Booking Services when the customer taps Book now.
  void selectService(CatalogService service, bool selected) {
    if (selected) {
      final limit = serviceLimitMessage([
        for (final s in shop.offeredServices)
          if (_services.contains(s.id) || s.id == service.id) s,
      ], durations: shop.durations);
      if (limit != null) {
        AppMessage.show(context, title: 'Too many services', message: '$limit.');
        return;
      }
    }
    setState(() => selected ? _services.add(service.id) : _services.remove(service.id));
  }

  // Displays the name, duration and cost of one service.
  Widget serviceTile(CatalogService service) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.selected,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.content_cut_rounded,
              color: AppColors.primary,
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.name,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${shop.minutesOf(service)} min',
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatRupees(shop.priceOf(service)),
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          Checkbox(
            value: _services.contains(service.id),
            activeColor: AppColors.primary,
            onChanged: shop.acceptingClients
                ? (value) => selectService(service, value == true)
                : null,
          ),
        ],
      ),
    );
  }

  // Displays the shop address and direction button.
  Widget locationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Location'),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: surfaceDecoration(),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.selected,
                child: Icon(
                  Icons.location_on_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  addressLabel,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                  ),
                ),
              ),
              TextButton(
                onPressed: openDirections,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
                child: const Text('Directions'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  BoxDecoration surfaceDecoration() => BoxDecoration(
    color: AppColors.surface,
    border: Border.all(
      color: AppColors.border,
    ),
    borderRadius: BorderRadius.circular(20),
  );

  // Reuses the section heading style.
  Widget sectionTitle(String title) => Text(
    title,
    style: const TextStyle(
      color: AppColors.text,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
    ),
  );

  // Displays the selected services and opens the booking screen.
  Widget bookingBar() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(
              color: AppColors.border,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C000000),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your next appointment',
                      style: TextStyle(
                        color: AppColors.secondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _services.isEmpty
                          ? shop.priceLabel
                          : '${_services.length} selected · ${formatRupees(shop.offeredServices.where((s) => _services.contains(s.id)).fold<int>(0, (total, s) => total + shop.priceOf(s)))}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: !shop.acceptingClients ||
                    shop.offeredServices.isEmpty
                    ? null
                    : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    // Reuse CustomerBookingServiceScreen from customer_booking_service_screen.dart.
                    builder: (_) => CustomerBookingServiceScreen(
                      shop: shop,
                      previousServiceIds: _services.toList(),
                    ),
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: const Text(
                  'Book now',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
