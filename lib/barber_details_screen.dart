// Customer-facing shop details, using the same palette and photo as Discover.
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'constants/app_colors.dart';
import 'constants/service_catalog.dart';
import 'screens/customer_booking_screen.dart';
import 'widgets/app_logo.dart';
import 'widgets/app_message.dart';
import 'widgets/shop_model.dart';
import 'widgets/shop_photo.dart';
import 'widgets/customer_review_widgets.dart';

class BarberDetailsScreen extends StatefulWidget {
  const BarberDetailsScreen({super.key, required this.shop, this.onFavouriteTap});

  final ShopModel shop;
  final VoidCallback? onFavouriteTap;

  @override
  State<BarberDetailsScreen> createState() => _BarberDetailsScreenState();
}

class _BarberDetailsScreenState extends State<BarberDetailsScreen> {
  ShopModel get shop => widget.shop;

  // Keep the saved heart in sync with the Discover screen.
  void toggleFavourite() {
    if (widget.onFavouriteTap != null) {
      widget.onFavouriteTap!();
    } else {
      shop.isFavourite = !shop.isFavourite;
    }
    setState(() {});
  }

  Future<void> openDirections() async {
    final lat = shop.latitude;
    final lng = shop.longitude;
    if (!lat.isFinite || !lng.isFinite || lat.abs() > 90 || lng.abs() > 180 || (lat == 0 && lng == 0)) {
      AppMessage.show(context, title: 'Location unavailable', message: 'This shop has not published a valid location.');
      return;
    }
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1', 'destination': '$lat,$lng',
    });
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) { /* Show a friendly recovery message below. */ }
    if (mounted) AppMessage.show(context, title: 'Unable to open directions', message: 'Open your maps app and search for the shop address.');
  }

  @override
  Widget build(BuildContext context) {
    final shortScreen = MediaQuery.sizeOf(context).height < 520 ||
        MediaQuery.textScalerOf(context).scale(14) > 20;
    return Scaffold(
      backgroundColor: AppColors.background,
      // Use the same logo as the other customer screens, not a text title.
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
        ),
        title: const AppLogo(size: 34, showText: false),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
            const Text('Opening hours are not listed yet.',
                style: TextStyle(color: AppColors.secondary, fontSize: 13)),
            const SizedBox(height: 24),
            sectionTitle('Reviews'),
            const SizedBox(height: 8),
            ShopReviewsSection(barberId: shop.placeId),
            if (shortScreen) bookingBar(),
          ],
        ),
      ),
      // Only the booking action, not the four-tab customer navigation bar.
      bottomNavigationBar: shortScreen ? null : bookingBar(),
    );
  }

  // The photo is real shop data. A small frosted heart sits over the image.
  Widget photoSection() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: 222,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ShopPhoto(shop: shop),
            Positioned(
              top: 12,
              right: 12,
              child: ClipOval(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.85),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: shop.isFavourite ? 'Remove favourite' : 'Add favourite',
                      onPressed: toggleFavourite,
                      icon: Icon(shop.isFavourite ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                          color: shop.isFavourite ? AppColors.danger : AppColors.primary),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget shopInformation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('SHOP DETAILS', style: TextStyle(color: AppColors.primary,
            fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1.5)),
        const SizedBox(height: 6),
        Text(shop.name, style: const TextStyle(color: AppColors.text,
            fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -1,
            height: 1.18)),
        const SizedBox(height: 9),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.location_on_outlined, size: 17, color: AppColors.primary),
          const SizedBox(width: 5),
          Expanded(child: Text(shop.address.trim().isEmpty ? 'Address not listed' : shop.address,
              style: const TextStyle(color: AppColors.secondary, fontSize: 13))),
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: AppColors.selected,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(12)),
            child: ShopRatingRow(barberId: shop.placeId),
          ),
          infoChip(Icons.content_cut_rounded, shop.priceLabel),
        ]),
      ],
    );
  }

  // Small matching information pills.
  Widget infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: AppColors.selected,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: AppColors.primary),
        const SizedBox(width: 5),
        Flexible(child: Text(label, style: const TextStyle(color: AppColors.primary,
            fontSize: 12, fontWeight: FontWeight.w600))),
      ]),
    );
  }

  // Services are read from the shared catalog, not a hardcoded menu.
  Widget servicesSection() {
    final services = shop.offeredServices;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(child: sectionTitle('Services')),
          Text('${services.length} offered', style: const TextStyle(
              color: AppColors.secondary, fontSize: 12)),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: surfaceDecoration(),
          child: services.isEmpty
              ? const Padding(padding: EdgeInsets.symmetric(vertical: 14),
              child: Text('This shop has not published any services yet.',
                  style: TextStyle(color: AppColors.secondary, fontSize: 13)))
              : Column(children: [
            for (int i = 0; i < services.length; i++) ...[
              serviceTile(services[i]),
              if (i < services.length - 1)
                const Divider(color: AppColors.border, height: 1),
            ],
          ]),
        ),
      ],
    );
  }

  Widget serviceTile(CatalogService service) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: AppColors.selected,
              borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.content_cut_rounded, color: AppColors.primary, size: 17),
        ),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(service.name, style: const TextStyle(color: AppColors.text,
              fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('${service.minutes} min', style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
        ])),
        const SizedBox(width: 8),
        // This salon's own price (catalog price where it has none).
        Text(formatRupees(shop.priceOf(service)), style: const TextStyle(color: AppColors.primary,
            fontSize: 14, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget locationSection() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      sectionTitle('Location'),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: surfaceDecoration(),
        child: Row(children: [
          const CircleAvatar(backgroundColor: AppColors.selected,
              child: Icon(Icons.location_on_outlined, color: AppColors.primary)),
          const SizedBox(width: 10),
          Expanded(child: Text(shop.address.trim().isEmpty ? 'Address not listed' : shop.address,
              style: const TextStyle(color: AppColors.text, fontSize: 13))),
          TextButton(
            onPressed: openDirections,
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Directions'),
          ),
        ]),
      ),
    ]);
  }

  BoxDecoration surfaceDecoration() => BoxDecoration(
    color: AppColors.surface,
    border: Border.all(color: AppColors.border),
    borderRadius: BorderRadius.circular(20),
  );

  Widget sectionTitle(String title) => Text(title, style: const TextStyle(
      color: AppColors.text, fontSize: 20, fontWeight: FontWeight.w700,
      letterSpacing: -0.5));

  // Keep the existing booking flow and a simple fixed bottom action.
  Widget bookingBar() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [BoxShadow(color: Color(0x0C000000),
                blurRadius: 18, offset: Offset(0, 4))],
          ),
          child: Row(children: [
            Expanded(child: Column(mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Your next appointment', style: TextStyle(
                      color: AppColors.secondary, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text(shop.priceLabel, style: const TextStyle(color: AppColors.primary,
                      fontSize: 14, fontWeight: FontWeight.w700)),
                ])),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => CustomerBookingScreen(shop: shop),
              )),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
              child: const Text('Book now', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }
}