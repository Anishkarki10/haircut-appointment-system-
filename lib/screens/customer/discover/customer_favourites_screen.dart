// Used by Customer · Discover · Favourites.
// Lists saved shops and lets the customer remove a favourite.
// Displays shops saved by the current customer.
import 'package:flutter/material.dart';

import '../../../constants/app_colors.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../model/shop_model.dart';
import '../../../utils/customer/customer_connection.dart';
import '../../../widgets/customer/navigation_and_layout/customer_connection_card.dart';
import '../../../widgets/customer/discover/customer_loading_shimmer.dart';
import '../../../widgets/customer/discover/customer_shop_card.dart';

// A small page inside Discover, not a separate navigation tab.
class CustomerFavouritesScreen extends StatelessWidget {
  const CustomerFavouritesScreen({
    super.key,
    required this.shops,
    required this.savedCount,
    required this.loading,
    required this.error,
    this.shopError,
    this.refreshing = false,
    required this.onBack,
    required this.onRefresh,
    required this.onShopTap,
    required this.onFavouriteTap,
    required this.distanceLabel,
  });

  final List<ShopModel> shops;
  final int savedCount;
  final bool loading;
  final bool error;
  final String? shopError;
  final bool refreshing;
  final VoidCallback onBack;
  final Future<void> Function() onRefresh;
  final ValueChanged<ShopModel> onShopTap;
  final ValueChanged<ShopModel> onFavouriteTap;
  final String? Function(ShopModel) distanceLabel;

  // Keep the same colors and card shapes as the Discover screen.
  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final unavailableCount = savedCount - shops.length;

    // Keep the existing pull-to-refresh action for this page.
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18, 14, 18, 20 + bottomPadding),
        children: [
          // Reuse CustomerPageHeader from customer_page_header.dart.
          CustomerPageHeader(
            title: 'Favourites',
            subtitle: loading ? 'Loading…' : '$savedCount saved',
            showBack: true,
            backTooltip: 'Back to Discover',
            onBack: onBack,
          ),
          const SizedBox(height: 12),
          const Text('Keep your favourite barber shops in one place.',
              style: TextStyle(fontSize: 13, color: AppColors.secondary)),
          const SizedBox(height: 18),
          if (loading || (refreshing && shops.isEmpty))
            // Reuse LoadingShimmer from customer_loading_shimmer.dart.
            const LoadingShimmer()
          else ...[
            if (refreshing) ...[
              const LinearProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 12),
            ],
            if (CustomerConnection.isConnectionError(shopError)) ...[
              // Reuse CustomerConnectionCard from customer_connection_card.dart.
              CustomerConnectionCard(
                message: shops.isEmpty
                    ? 'Check your connection to load your saved favourites.'
                    : 'Showing previously loaded favourites. Reconnect to update them.',
                retrying: refreshing,
                onRetry: onRefresh,
              ),
              const SizedBox(height: 12),
            ] else if (error || shopError != null) ...[
              emptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load shops',
                message: 'Try refreshing your saved favourites.',
                action: 'Retry',
                onAction: () { onRefresh(); },
              ),
              const SizedBox(height: 12),
            ],
            // Preserve previously loaded shops when a refresh fails.
            if (!error) ...[
              if (shops.isEmpty && shopError == null)
                emptyState(
                  icon: Icons.favorite_border_rounded,
                  title: savedCount == 0 ? 'No favourites yet' : 'No saved shops available',
                  message: savedCount == 0
                      ? 'Tap the heart on a barber shop to save it here.'
                      : 'Your saved shops are unavailable right now. Pull down to check again.',
                  action: 'Discover shops',
                  onAction: onBack,
                )
              else
                for (final shop in shops)
                  // Reuse ShopCard from customer_shop_card.dart.
                  ShopCard(
                    key: ValueKey(shop.placeId),
                    shop: shop,
                    distanceLabel: distanceLabel(shop),
                    onTap: () => onShopTap(shop),
                    onFavouriteTap: () => onFavouriteTap(shop),
                  ),
              // Keep the saved IDs if a shop temporarily becomes unavailable.
              if (unavailableCount > 0 && shops.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 12),
                  child: Text(
                    '$unavailableCount saved ${unavailableCount == 1 ? 'shop is' : 'shops are'} currently unavailable.',
                    style: const TextStyle(fontSize: 12, color: AppColors.secondary),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }

  // Show a clear empty state instead of adding placeholder shops.
  Widget emptyState({
    required IconData icon,
    required String title,
    required String message,
    required String action,
    required VoidCallback onAction,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.selected,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(
            fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text,
          )),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(
            color: AppColors.secondary, fontSize: 13,
          )),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(action),
          ),
        ],
      ),
    );
  }
}