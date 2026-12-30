// Used by Customer · Discover · Suggested Style.
// Finds shops for a style and passes the selection to Booking Services.
// US21: Find salons offering the selected style and open the existing booking flow.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_colors.dart';
import '../../../constants/service_catalog.dart';
import '../../../model/customer_haircut_style.dart';
import '../../../utils/customer/face_scan/customer_face_style_shops.dart';
import '../../../viewmodel/customer_discover_view_model.dart';
import '../../../viewmodel/shop_view_model.dart';
import '../../../viewmodel/user_view_model.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../booking/customer_booking_service_screen.dart';

class CustomerFaceStyleShopsScreen extends StatelessWidget {
  const CustomerFaceStyleShopsScreen({
    super.key, required this.style, required this.discover, required this.uid,
  });

  final CustomerHaircutStyle style;
  final CustomerDiscoverViewModel discover;
  final String uid;

  // Reuse the existing booking screen with the salon's actual service ID.
  // Send the selected shop to Booking Services so the customer does not have to find it again.
  void openBooking(BuildContext context, CustomerStyleShopMatch match) {
    discover.rememberShop(match.shop);
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => CustomerBookingServiceScreen(
        shop: match.shop,
        previousServiceIds: [match.service.id],
      ),
    ));
  }

  Widget shopCard(BuildContext context, CustomerStyleShopMatch match) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(match.shop.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${match.shop.address} · ${match.distance.toStringAsFixed(1)} km',
                style: const TextStyle(color: AppColors.secondary)),
            const SizedBox(height: 8),
            Text('${match.service.name} · ${formatRupees(match.shop.priceOf(match.service))}',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
            if (!match.exact)
              const Text('Confirm this style with the salon before booking.',
                  style: TextStyle(color: AppColors.secondary)),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: () => openBooking(context, match),
                child: Text(match.exact ? 'Book this style' : 'Book a haircut'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Watch the shared shop data, rather than duplicating Firestore queries.
    context.watch<ShopViewModel>();
    if (context.watch<UserViewModel>().userId != uid) {
      return const Scaffold(body: Center(child: Text('Please sign in again.')));
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomerPageBody(
        header: CustomerPageHeader(
          title: style.name,
          subtitle: 'Nearby salons',
          showBack: true,
          onBack: () => Navigator.pop(context),
        ),
        child: AnimatedBuilder(
          animation: discover,
          builder: (context, _) {
            final matches = findCustomerStyleShops(
              style: style,
              shops: discover.publishedShops,
              location: discover.currentLocation,
              radius: discover.radius,
            );
            final exact = matches.where((match) => match.exact);
            final alternatives = matches.where((match) => !match.exact);

            return RefreshIndicator(
              onRefresh: discover.refreshDiscover,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(style.imageAsset, height: 200, fit: BoxFit.cover, alignment: Alignment.topCenter),
                  ),
                  const SizedBox(height: 16),
                  if (discover.shopDataLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (discover.currentLocation == null) ...[
                    const Text('Select your location in Discover to find shops nearby.'),
                    TextButton(onPressed: discover.locateCustomer, child: const Text('Use current location')),
                    if (discover.locationMessage != null) Text(discover.locationMessage!),
                  ] else if (discover.shopDataError) ...[
                    const Text('Could not load shops. Check your connection.'),
                    TextButton(onPressed: discover.refreshDiscover, child: const Text('Retry')),
                  ] else ...[
                    Text('Within ${discover.kmLabel}', style: const TextStyle(color: AppColors.secondary)),
                    const SizedBox(height: 12),
                    const Text('Salons offering this style', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (exact.isEmpty)
                      const Text('No nearby salon currently lists this exact style.'),
                    for (final match in exact) shopCard(context, match),
                    if (alternatives.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      const Text('Other haircut salons', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      for (final match in alternatives) shopCard(context, match),
                    ],
                    if (matches.isEmpty)
                      const Text('Try a larger distance in Discover or pull down to refresh.'),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
