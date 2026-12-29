// Discover shares one photo and details layout across four sections.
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

// The first three sections scroll sideways. Nearby opens four rows before See all.
class DiscoverShopSection extends StatefulWidget {
  const DiscoverShopSection({
    super.key, required this.title, required this.shops, required this.onOpen,
    required this.onHeart, this.onMap, this.message, this.vertical = false,
    this.isNew = false,
  });

  final String title;
  final List<ShopModel> shops;
  final ValueChanged<ShopModel> onOpen;
  final ValueChanged<ShopModel> onHeart;
  final VoidCallback? onMap;
  final Widget? message;
  final bool vertical;
  final bool isNew;

  @override
  State<DiscoverShopSection> createState() => _DiscoverShopSectionState();
}

class _DiscoverShopSectionState extends State<DiscoverShopSection> {
  bool expanded = false;

  Widget card(int index) {
    final shop = widget.shops[index];
    return _ShopCard(
      key: ValueKey(shop.placeId),
      shop: shop,
      vertical: widget.vertical,
      isNew: widget.isNew,
      onOpen: () => widget.onOpen(shop),
      onHeart: () => widget.onHeart(shop),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.shops.length;
    final canExpand = widget.vertical && context.read<CustomerDiscoverViewModel>().showPicks && count > 4;
    return SliverMainAxisGroup(slivers: [
      SliverToBoxAdapter(child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(widget.title, style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text,
                )),
              ),
              Wrap(children: [
                if (widget.onMap != null)
                  TextButton.icon(onPressed: widget.onMap,
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Map')),
                if (canExpand)
                  TextButton(
                    onPressed: () => setState(() => expanded = !expanded),
                    child: Text(expanded ? 'Show less' : 'See all'),
                  ),
              ]),
            ],
          ),
          ?widget.message,
        ]),
      )),
      if (widget.vertical)
        SliverList.builder(
          itemCount: canExpand && !expanded ? 4 : count,
          itemBuilder: (_, index) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: card(index),
          ),
        )
      else if (count > 0)
        SliverToBoxAdapter(child: LayoutBuilder(builder: (context, bounds) {
          // Let the next photo peek out to make swiping obvious.
          final width = (bounds.maxWidth * .65).clamp(190.0, 330.0).toDouble();
          final scale = MediaQuery.textScalerOf(context);
          final height = width / 1.5 + scale.scale(16) * 2.6 + scale.scale(13) * 2.8 + 28;
          return SizedBox(
            height: height,
            child: ListView.separated(
              key: PageStorageKey(widget.title),
              primary: false,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: count,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, index) => SizedBox(width: width, child: card(index)),
            ),
          );
        })),
    ]);
  }
}

// The same heart, photo, price and address are used in both orientations.
class _ShopCard extends StatelessWidget {
  const _ShopCard({
    super.key, required this.shop, required this.vertical, required this.isNew,
    required this.onOpen, required this.onHeart,
  });

  final ShopModel shop;
  final bool vertical;
  final bool isNew;
  final VoidCallback onOpen;
  final VoidCallback onHeart;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerDiscoverViewModel>();
    final saved = vm.favouriteIds.contains(shop.placeId);
    final distance = shopDistanceLabel(vm.currentLocation, shop)?.replaceFirst(' away', '');
    final address = [
      ?distance,
      if (shop.address.trim().isNotEmpty) shop.address,
    ].join(' · ');
    final heart = IconButton(
      tooltip: saved ? 'Remove favourite' : 'Add favourite',
      onPressed: onHeart,
      style: IconButton.styleFrom(
        foregroundColor: saved ? AppColors.danger : (vertical ? AppColors.secondary : Colors.white),
        backgroundColor: vertical ? Colors.transparent : Colors.black38,
      ),
      icon: Icon(saved ? Icons.favorite : Icons.favorite_border, size: 21),
    );

    // Ranking already loaded the reviews. Avoid a separate listener in each row.
    final feed = vm.ratings.feeds[shop.placeId];
    final Widget rating;
    if (!vm.showPicks && !vm.filters.needsRatings) {
      rating = ShopRatingRow(barberId: shop.placeId);
    } else if (feed != null && !(feed.isCached && feed.count == 0)) {
      rating = Row(mainAxisSize: MainAxisSize.min, children: [
        if (feed.count > 0) const Icon(Icons.star_rounded, size: 17, color: AppColors.star),
        Text(feed.count > 0 ? feed.average.toStringAsFixed(1) : 'No reviews',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ]);
    } else {
      rating = Text(vm.failedRating(shop.placeId) ? 'Unavailable' : '…');
    }

    const muted = TextStyle(color: AppColors.secondary, fontSize: 13, height: 1.35);
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(shop.name, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text,
                  fontSize: 16, height: 1.25))),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: vertical ? 62 : 80),
            child: FittedBox(fit: BoxFit.scaleDown, child: rating),
          ),
        ]),
        const SizedBox(height: 3),
        Text(address.isEmpty ? 'Area unavailable' : address,
            maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
        const SizedBox(height: 3),
        Text([
          shop.priceLabel,
          if (feed != null && feed.count > 0)
            '${feed.count} ${feed.count == 1 ? "review" : "reviews"}',
        ].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
      ],
    );

    final photo = ShopPhoto(shop: shop);
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: vertical ? const BorderSide(color: AppColors.border) : BorderSide.none,
      ),
      child: InkWell(
        onTap: onOpen,
        child: vertical
            ? Row(children: [
          SizedBox.square(dimension: 104, child: photo),
          const SizedBox(width: 12),
          Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: details)),
          heart,
        ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AspectRatio(aspectRatio: 1.5, child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(fit: StackFit.expand, children: [
              photo,
              Positioned(top: 5, right: 5, child: heart),
              if (isNew)
                const Positioned(top: 12, left: 12, child: DecoratedBox(
                  decoration: ShapeDecoration(color: Colors.white, shape: StadiumBorder()),
                  child: Padding(padding: EdgeInsets.symmetric(vertical: 5, horizontal: 12),
                      child: Text('New', style: TextStyle(
                          color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700))),
                )),
            ]),
          )),
          const SizedBox(height: 10),
          details,
        ]),
      ),
    );
  }
}