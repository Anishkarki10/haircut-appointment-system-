// Used by Customer · Profile · My Reviews.
// Lists the signed-in customer's own reviews.
// Shows the reviews left by the current customer.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../constants/app_colors.dart';
import '../../../repo/review_repo.dart';
import '../../../repo/shop_repo.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/customer/reviews/customer_my_review_card.dart';
import '../../../widgets/shared/app_message.dart';
import '../discover/customer_barber_details_screen.dart';

class CustomerMyReviewsScreen extends StatefulWidget {
  const CustomerMyReviewsScreen({super.key});

  @override
  State<CustomerMyReviewsScreen> createState() => _CustomerMyReviewsScreenState();
}

class _CustomerMyReviewsScreenState extends State<CustomerMyReviewsScreen> {
  // Reuse CustomerReviewRepo from review_repo.dart.
  final repo = CustomerReviewRepo();
  late Future<List<ReviewTarget>> reviews;
  bool opening = false;

  @override
  void initState() {
    super.initState();
    // Set up the initial data or controller when this screen opens.
    reviews = repo.loadMyReviews();
  }

  Future<void> refresh() async {
    final result = repo.loadMyReviews();
    setState(() => reviews = result);
    try {
      await result;
    } catch (_) {
      // The screen shows the error and retry button.
    }
  }

  // Open the original shop using its saved ID.
  // Use the shop linked to the review to open Shop Details.
  Future<void> openShop(ReviewTarget target) async {
    if (opening) return;
    setState(() => opening = true);
    try {
      // Get ShopRepo from shop_repo.dart through Provider to call its actions.
      final shop = await context.read<ShopRepo>().getMyShop(target.appointment.barberId);
      // The screen may have closed while waiting for an async request.
      if (!mounted) return;
      if (shop == null) {
        // Use the shared AppMessage helper from app_message.dart.
        AppMessage.show(context, title: 'Shop unavailable',
            message: 'This shop is no longer published.', type: MessageType.info);
        return;
      }
      await Navigator.push(context, MaterialPageRoute(
        // Reuse BarberDetailsScreen from customer_barber_details_screen.dart.
        builder: (_) => BarberDetailsScreen(shop: shop),
      ));
    } catch (_) {
      if (mounted) {
        AppMessage.show(context, title: 'Could not open shop',
            message: 'Check your connection and try again.', type: MessageType.error);
      }
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      // Reuse CustomerPageBody from customer_page_header.dart.
      body: CustomerPageBody(
        // Reuse CustomerPageHeader from customer_page_header.dart.
        header: CustomerPageHeader(title: 'My reviews', showBack: true,
            onBack: () => Navigator.pop(context)),
        child: FutureBuilder<List<ReviewTarget>>(
          future: reviews,
          builder: (context, snapshot) {
            // Show the loading state until the first result arrives.
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            // Handle a failed request separately from an empty result.
            if (snapshot.hasError) {
              return Center(child: TextButton(onPressed: refresh,
                  child: const Text('Could not load reviews. Retry')));
            }
            final items = snapshot.data ?? [];
            // Keep the existing pull-to-refresh action for this page.
            return RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  if (items.isEmpty)
                    const Padding(padding: EdgeInsets.only(top: 64),
                        child: Center(child: Text('You have not reviewed any visits yet.'))),
                  for (final item in items)
                    // Reuse CustomerMyReviewCard from customer_my_review_card.dart.
                    CustomerMyReviewCard(target: item,
                        onTap: opening ? null : () => openShop(item)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}