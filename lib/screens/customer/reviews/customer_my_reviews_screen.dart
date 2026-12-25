import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../repo/shared/review_repo.dart';
import '../../../repo/shared/shop_repo.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/customer/reviews/customer_my_review_card.dart';
import '../../../widgets/shared/app_message.dart';
import '../barber_details_and_photo/customer_barber_details_screen.dart';

class CustomerMyReviewsScreen extends StatefulWidget {
  const CustomerMyReviewsScreen({super.key});

  @override
  State<CustomerMyReviewsScreen> createState() => _CustomerMyReviewsScreenState();
}

class _CustomerMyReviewsScreenState extends State<CustomerMyReviewsScreen> {
  final repo = CustomerReviewRepo();
  late Future<List<ReviewTarget>> reviews;
  bool opening = false;

  @override
  void initState() {
    super.initState();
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
  Future<void> openShop(ReviewTarget target) async {
    if (opening) return;
    setState(() => opening = true);
    try {
      final shop = await context.read<ShopRepo>().getMyShop(target.appointment.barberId);
      if (!mounted) return;
      if (shop == null) {
        AppMessage.show(context, title: 'Shop unavailable',
            message: 'This shop is no longer published.', type: MessageType.info);
        return;
      }
      await Navigator.push(context, MaterialPageRoute(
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
      body: CustomerPageBody(
        header: CustomerPageHeader(title: 'My reviews', showBack: true,
            onBack: () => Navigator.pop(context)),
        child: FutureBuilder<List<ReviewTarget>>(
          future: reviews,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: TextButton(onPressed: refresh,
                  child: const Text('Could not load reviews. Retry')));
            }
            final items = snapshot.data ?? [];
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