import 'dart:async';

import 'package:flutter/material.dart';

import '../../constants/shared/app_colors.dart';
import '../../constants/shared/app_images.dart';
import '../../model/shared/shop_model.dart';
import '../../repo/shop_photo_repo.dart';

// The salon's cover photo followed by its extra photos (US33), as slides the
// customer swipes through. Tapping a slide opens it full screen.
// With more than one photo it moves on by itself every few seconds.
class ShopPhotoSlider extends StatefulWidget {
  const ShopPhotoSlider({
    super.key,
    required this.shop,
    this.topRight,
    this.height = 300,
    this.repo,
    this.autoSlide = const Duration(milliseconds: 3500),
  });

  final ShopModel shop;
  final Widget? topRight; // e.g. the favourite button
  final double height; // shorter on small screens, see build
  final ShopPhotoRepo? repo; // tests pass their own
  final Duration autoSlide; // time on each photo before the next one

  @override
  State<ShopPhotoSlider> createState() => _ShopPhotoSliderState();
}

class _ShopPhotoSliderState extends State<ShopPhotoSlider> {
  final pages = PageController();
  List<ImageProvider> gallery = [];
  int current = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    loadGallery();
  }

  @override
  void dispose() {
    timer?.cancel();
    pages.dispose();
    super.dispose();
  }

  // Start (or restart) the countdown to the next photo.
  void startAutoSlide() {
    timer?.cancel();
    if (photos.length < 2) return;
    timer = Timer.periodic(widget.autoSlide, (_) => nextPhoto());
  }

  void stopAutoSlide() {
    timer?.cancel();
    timer = null;
  }

  // Move to the next photo, back to the first after the last one.
  void nextPhoto() {
    final count = photos.length;
    if (!mounted || count < 2 || !pages.hasClients) return;
    // Phones with "reduce motion" turned on don't slide by themselves.
    if (MediaQuery.of(context).disableAnimations) return;
    final next = (current + 1) % count;
    pages.animateToPage(next, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);
  }

  // Extra photos are optional: if they fail to load, only the cover shows.
  Future<void> loadGallery() async {
    try {
      final photos = await (widget.repo ?? ShopPhotoRepo()).getGallery(widget.shop.placeId);
      if (!mounted) return;
      setState(() => gallery = [for (final p in photos) MemoryImage(p.bytes)]);
      startAutoSlide();
    } catch (e) {
      debugPrint('Salon photos: $e');
    }
  }

  // The uploaded cover, else the listing's image, else nothing.
  ImageProvider? get cover {
    final bytes = widget.shop.shopPhoto;
    if (bytes != null && bytes.isNotEmpty) return MemoryImage(bytes);
    final image = widget.shop.imageUrl.trim();
    if (image.isEmpty || image == AppImages.placeholder) return null;
    if (image.startsWith('https://') || image.startsWith('http://')) return NetworkImage(image);
    return AssetImage(image);
  }

  List<ImageProvider> get photos => [?cover, ...gallery];

  // No sliding behind the full-screen view; it starts again on the way back.
  Future<void> openFullScreen(int index) async {
    stopAutoSlide();
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ShopPhotoGalleryScreen(photos: photos, initialIndex: index, title: widget.shop.name),
    ));
    if (mounted) startAutoSlide();
  }

  Widget placeholder() => const ColoredBox(
        color: AppColors.avatar,
        child: Center(child: Icon(Icons.content_cut, color: AppColors.primary, size: 28)),
      );

  @override
  Widget build(BuildContext context) {
    final list = photos;
    // Never more than about half of a short screen, so the details still show.
    final maxHeight = MediaQuery.sizeOf(context).height * 0.45;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: widget.height < maxHeight ? widget.height : maxHeight,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (list.isEmpty)
              placeholder()
            else
              // Holding a finger on the photos pauses the sliding.
              Listener(
                onPointerDown: (_) => stopAutoSlide(),
                onPointerUp: (_) => startAutoSlide(),
                onPointerCancel: (_) => startAutoSlide(),
                child: PageView.builder(
                  controller: pages,
                  itemCount: list.length,
                  onPageChanged: (i) => setState(() => current = i),
                  itemBuilder: (context, i) => Semantics(
                    button: true,
                    label: 'Salon photo ${i + 1} of ${list.length}. Open full screen',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () => openFullScreen(i),
                      child: Image(
                        image: list[i],
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => placeholder(),
                      ),
                    ),
                  ),
                ),
              ),
            // A soft shade at the bottom so the dots are easy to see.
            if (list.length > 1)
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 56,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x66000000)],
                      ),
                    ),
                  ),
                ),
              ),
            if (list.length > 1) ...[
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0x8C000000), borderRadius: BorderRadius.circular(20)),
                  child: Text('${current + 1}/${list.length}',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 12,
                child: IgnorePointer(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < list.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == current ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == current ? Colors.white : Colors.white60,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (widget.topRight != null) Positioned(top: 12, right: 12, child: widget.topRight!),
          ],
        ),
      ),
    );
  }
}

// Full-screen photos the customer can swipe through and pinch to zoom.
class ShopPhotoGalleryScreen extends StatefulWidget {
  const ShopPhotoGalleryScreen({super.key, required this.photos, this.initialIndex = 0, this.title = ''});

  final List<ImageProvider> photos;
  final int initialIndex;
  final String title;

  @override
  State<ShopPhotoGalleryScreen> createState() => _ShopPhotoGalleryScreenState();
}

class _ShopPhotoGalleryScreenState extends State<ShopPhotoGalleryScreen> {
  late final pages = PageController(initialPage: widget.initialIndex);
  late int current = widget.initialIndex;

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.photos.length;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(count > 1 ? '${current + 1} of $count' : widget.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: PageView.builder(
          controller: pages,
          itemCount: count,
          onPageChanged: (i) => setState(() => current = i),
          itemBuilder: (context, i) => InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: SizedBox.expand(
              child: Image(
                image: widget.photos[i],
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
                      SizedBox(height: 12),
                      Text('Unable to load this photo', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
