// Discover uses the same two-column layout for all three shop lists.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/shop_model.dart';
import '../../../utils/customer/customer_location.dart';
import '../../../viewmodel/customer/customer_discover_view_model.dart';
import '../../shared/review_widgets.dart';
import '../../shared/shop_photo.dart';

// The notification bell also uses this button and passes its unread count.
class DiscoverIconButton extends StatelessWidget {
  const DiscoverIconButton(this.icon, this.onTap, {
    super.key, required this.tooltip, this.count = 0,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Badge.count(
      count: count,
      isLabelVisible: count > 0,
      child: IconButton.outlined(
        tooltip: tooltip,
        onPressed: onTap,
        style: IconButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white54,
          side: const BorderSide(color: Colors.white38),
        ),
        icon: Icon(icon, size: 21),
      ),
    );
  }
}

// Only the title, data and optional actions change between sections.
class DiscoverShopSection extends StatefulWidget {
  const DiscoverShopSection({
    super.key,
    required this.title,
    required this.shops,
    required this.onOpen,
    required this.onHeart,
    this.onMap,
    this.message,
    this.preview = true,
    this.recent = false,
  });

  final String title;
  final List<ShopModel> shops;
  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<ShopModel> onHeart;
  final VoidCallback? onMap;
  final Widget? message;
  final bool preview;
  final bool recent;

  @override
  State<DiscoverShopSection> createState() => _DiscoverShopSectionState();
}

class _DiscoverShopSectionState extends State<DiscoverShopSection> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    // Start with one row so nearby shops don't push every other section down.
    final canExpand = widget.preview && widget.shops.length > 2;
    final count = canExpand && !expanded ? 2 : widget.shops.length;
    final columns = MediaQuery.sizeOf(context).width < 340 ||
        MediaQuery.textScalerOf(context).scale(14) > 19 ? 1 : 2;

    // Build more rows only as the customer scrolls to them.
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      sliver: SliverList.builder(
        itemCount: 1 + (count + columns - 1) ~/ columns,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(widget.title, style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.text,
                    )),
                  ),
                  Wrap(children: [
                    if (widget.onMap != null)
                      TextButton.icon(
                        onPressed: widget.onMap,
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Map'),
                      ),
                    if (canExpand)
                      TextButton(
                        onPressed: () => setState(() => expanded = !expanded),
                        child: Text(expanded ? 'Show less' : 'See all'),
                      ),
                  ]),
                ],
              ),
              ?widget.message,
            ]);
          }

          // Leave the last slot empty for an odd count. A single shop stays the same width.
          final start = (index - 1) * columns;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (int i = 0; i < columns; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: start + i >= count
                      ? const SizedBox.shrink()
                      : _ShopCard(
                    shop: widget.shops[start + i],
                    recent: widget.recent,
                    onOpen: widget.onOpen,
                    onHeart: widget.onHeart,
                  ),
                ),
              ],
            ]),
          );
        },
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.recent, required this.shop, required this.onOpen, required this.onHeart});

  final bool recent;
  final ShopModel shop;
  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<ShopModel> onHeart;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerDiscoverViewModel>();
    final saved = vm.favouriteIds.contains(shop.placeId);
    final distance = shopDistanceLabel(vm.currentLocation, shop)?.replaceFirst(' away', '');
    final feed = vm.ratings.feeds[shop.placeId];

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onOpen(shop),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // ShopPhoto handles missing images. Every photo uses the same crop.
          AspectRatio(
            aspectRatio: 1.4,
            child: Stack(fit: StackFit.expand, children: [
              ShopPhoto(shop: shop),
              Positioned(
                top: 6, right: 6,
                child: IconButton.filled(
                  tooltip: saved ? 'Remove favourite' : 'Add favourite',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: saved ? AppColors.danger : AppColors.text,
                  ),
                  onPressed: () => onHeart(shop),
                  icon: Icon(saved ? Icons.favorite : Icons.favorite_border, size: 21),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(shop.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, height: 1.25,
                      fontWeight: FontWeight.w700, color: AppColors.text)),
              const SizedBox(height: 4),
              // Use the rating already loaded for ranking. Other shops use the shared review widget.
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(12) * 1.6,
                width: double.infinity,
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (feed != null) ...[
                      Icon(feed.count > 0 ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 17, color: feed.count > 0 ? AppColors.star : AppColors.secondary),
                      const SizedBox(width: 3),
                      Text(feed.isCached && feed.count == 0 ? 'Checking ratings…' : feed.label,
                          style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
                    ] else if (vm.failedRating(shop.placeId))
                      const Text('Rating unavailable', style: TextStyle(fontSize: 12))
                    else if (shop.acceptingClients && (vm.filters.needsRatings ||
                          (vm.showPicks && !recent)))
                        const Text('Checking ratings…', style: TextStyle(fontSize: 12))
                      else
                        ShopRatingRow(barberId: shop.placeId),
                    if (distance != null)
                      Text('  ·  $distance', style: const TextStyle(
                          fontSize: 12, color: AppColors.secondary)),
                  ]),
                ),
              ),
              const SizedBox(height: 4),
              Text(shop.priceLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, height: 1.3,
                      fontWeight: FontWeight.w700, color: AppColors.primary)),
            ]),
          ),
        ]),
      ),
    );
  }
}