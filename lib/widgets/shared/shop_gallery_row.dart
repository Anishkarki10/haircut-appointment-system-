import 'package:flutter/material.dart';

import '../../constants/shared/app_colors.dart';
import '../../repo/shop_photo_repo.dart';
import '../../screens/customer/barber_details_and_photo/customer_shop_photo_screen.dart';

// US33: the salon's extra photos as a swipeable row under its cover photo.
// Shows nothing when the salon has none, or they could not be loaded.
class ShopGalleryRow extends StatefulWidget {
  const ShopGalleryRow({super.key, required this.shopId, this.repo});

  final String shopId;
  final ShopPhotoRepo? repo; // tests pass their own

  @override
  State<ShopGalleryRow> createState() => _ShopGalleryRowState();
}

class _ShopGalleryRowState extends State<ShopGalleryRow> {
  late final Future<List<ShopGalleryPhoto>> photos = load();

  Future<List<ShopGalleryPhoto>> load() async {
    try {
      return await (widget.repo ?? ShopPhotoRepo()).getGallery(widget.shopId);
    } catch (e) {
      debugPrint('Salon photos: $e');
      return [];
    }
  }

  void open(ShopGalleryPhoto photo) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => FullScreenShopPhoto(imageProvider: MemoryImage(photo.bytes)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ShopGalleryPhoto>>(
      future: photos,
      builder: (context, snapshot) {
        final list = snapshot.data ?? [];
        if (list.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) => Semantics(
                button: true,
                label: 'Salon photo ${i + 1} of ${list.length}. Open full screen',
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => open(list[i]),
                  borderRadius: BorderRadius.circular(14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 108,
                      color: AppColors.avatar,
                      child: Image.memory(list[i].bytes, fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
