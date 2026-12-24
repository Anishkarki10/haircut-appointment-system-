import 'package:flutter/material.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';
import '../../../utils/customer/customer_connection.dart';
import '../../../widgets/customer/customer_connection_card.dart';
import '../../../widgets/customer/customer_loading_shimmer.dart';
import '../../../widgets/customer/customer_shop_card.dart';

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

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 6, 16, 16 + bottomPadding),
        children: [
          Row(
            children: [
              Material(
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: IconButton(
                  tooltip: 'Back to Discover',
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_rounded,
                      color: AppColors.text, size: 21),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('Favourites', style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                  letterSpacing: -0.5,
                )),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.selected,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.favorite_rounded,
                        size: 15, color: AppColors.primary),
                    const SizedBox(width: 5),
                    Text(loading ? 'Loading…' : '$savedCount saved', style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    )),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text('Keep your favourite barber shops in one place.',
              style: TextStyle(fontSize: 13, color: AppColors.secondary)),
          const SizedBox(height: 18),
          if (loading || (refreshing && shops.isEmpty))
            const LoadingShimmer()
          else ...[
            if (refreshing) ...[
              const LinearProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 12),
            ],
            if (CustomerConnection.isConnectionError(shopError)) ...[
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