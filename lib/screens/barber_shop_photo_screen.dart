import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../constants/barber_theme.dart';
import '../repo/shop_photo_repo.dart';
import '../widgets/barber_button.dart';
import '../model/shared/shop_model.dart';
import '../widgets/shared/shop_photo.dart';

// A separate page for the public shop photo, not the personal profile photo.
class BarberShopPhotoScreen extends StatefulWidget {
  const BarberShopPhotoScreen({super.key, this.repo, this.pickImage, this.pickImages});

  // Tests pass in their own repo and photo pickers.
  final ShopPhotoRepo? repo;
  final Future<Uint8List?> Function()? pickImage;
  final Future<List<Uint8List>> Function(int limit)? pickImages;

  @override
  State<BarberShopPhotoScreen> createState() => _BarberShopPhotoScreenState();
}

class _BarberShopPhotoScreenState extends State<BarberShopPhotoScreen> {
  late final repo = widget.repo ?? ShopPhotoRepo();
  final picker = ImagePicker();
  ShopModel? shop;
  // US33: the extra photos, and the slot being saved right now.
  List<ShopGalleryPhoto> gallery = [];
  String? savingSlot;
  // While several photos save: how many are done out of how many.
  int savedCount = 0;
  int saveTotal = 0;
  Uint8List? chosenPhoto;
  bool loading = true;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    loadShop();
  }

  // A photo can only be added once a real shop location has been published.
  Future<void> loadShop() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await repo.getShop();
      final photos = result == null ? <ShopGalleryPhoto>[] : await repo.getGallery(result.placeId);
      if (!mounted) return;
      setState(() { shop = result; chosenPhoto = null; gallery = photos; });
    } catch (e) {
      if (mounted) setState(() => error = 'Could not load your salon. Please retry.');
      debugPrint('Shop photo load: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  // Pick an image from the gallery and shrink it to fit Firestore.
  // Null when the barber closes the picker.
  Future<Uint8List?> choosePhoto() async {
    final testPick = widget.pickImage;
    if (testPick != null) return testPick();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 640,
      maxHeight: 640,
      imageQuality: 55,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    return compressPhoto(await file.readAsBytes());
  }

  // Pick up to [limit] photos at once and shrink each one.
  // An empty list when the barber closes the picker.
  Future<List<Uint8List>> choosePhotos(int limit) async {
    final testPick = widget.pickImages;
    if (testPick != null) return testPick(limit);
    if (widget.pickImage != null) {
      final one = await widget.pickImage!();
      return one == null ? [] : [one];
    }
    final files = await picker.pickMultiImage(
      maxWidth: 640,
      maxHeight: 640,
      imageQuality: 55,
      limit: limit,
      requestFullMetadata: false,
    );
    return [for (final f in files.take(limit)) await compressPhoto(await f.readAsBytes())];
  }

  // Resize the chosen image before saving it in Firestore.
  Future<void> pickPhoto() async {
    if (saving) return;
    setState(() { saving = true; error = null; });
    try {
      final compressed = await choosePhoto();
      if (compressed != null && mounted) setState(() => chosenPhoto = compressed);
    } catch (e) {
      if (mounted) setState(() => error = 'Could not prepare this photo. Try a different image.');
      debugPrint('Shop photo pick: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  // Some gallery formats ignore the picker's JPEG quality setting.
  // Resize those images again until they fit the existing Firestore limit.
  Future<Uint8List> compressPhoto(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        final landscape = descriptor.width >= descriptor.height;
        final longest = landscape ? descriptor.width : descriptor.height;
        for (final size in [640, 512, 384, 320, 256, 192, 128]) {
          final edge = longest < size ? longest : size;
          final codec = await descriptor.instantiateCodec(
            targetWidth: landscape ? edge : null,
            targetHeight: landscape ? null : edge,
          );
          try {
            final frame = await codec.getNextFrame();
            try {
              // Keep an already small, readable single-frame image unchanged.
              if (longest <= size && size == 640 && codec.frameCount == 1 &&
                  bytes.length <= ShopPhotoRepo.maxPhotoBytes) {
                return bytes;
              }
              final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
              if (data != null && data.lengthInBytes <= ShopPhotoRepo.maxPhotoBytes) {
                return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
              }
            } finally {
              frame.image.dispose();
            }
          } finally {
            codec.dispose();
          }
        }
        throw StateError('Photo could not be compressed.');
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  // Keep the old image until the replacement has successfully saved.
  Future<void> savePhoto(Uint8List? bytes) async {
    if (saving || shop == null) return;
    setState(() { saving = true; error = null; });
    try {
      await repo.savePhoto(bytes);
      if (!mounted) return;
      setState(() { shop!.shopPhoto = bytes; chosenPhoto = null; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(bytes == null ? 'Salon photo removed' : 'Salon photo saved'),
      ));
    } catch (e) {
      if (mounted) setState(() => error = 'Could not save the photo. Check your connection and updated Firestore rules.');
      debugPrint('Shop photo save: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  // US33: pick a photo for [slot] and save it straight away.
  Future<void> addGalleryPhoto(String slot) async {
    if (saving || savingSlot != null) return;
    setState(() { savingSlot = slot; error = null; });
    try {
      final bytes = await choosePhoto();
      if (bytes == null || !mounted) return;
      await repo.saveGalleryPhoto(slot, bytes);
      if (!mounted) return;
      setState(() {
        gallery = [
          for (final p in gallery) if (p.slot != slot) p,
          ShopGalleryPhoto(slot: slot, bytes: bytes),
        ]..sort((a, b) => a.slot.compareTo(b.slot));
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo saved')));
    } catch (e) {
      if (mounted) setState(() => error = 'Could not save the photo. Check your connection and try again.');
      debugPrint('Gallery save: $e');
    } finally {
      if (mounted) setState(() => savingSlot = null);
    }
  }

  // Add several photos in one go, filling the free slots in order.
  Future<void> addGalleryPhotos() async {
    if (saving || savingSlot != null) return;
    final free = [
      for (final slot in ShopPhotoRepo.gallerySlots)
        if (!gallery.any((p) => p.slot == slot)) slot,
    ];
    if (free.isEmpty) return;
    setState(() { savingSlot = free.first; error = null; });
    var saved = 0;
    try {
      final photos = await choosePhotos(free.length);
      if (photos.isEmpty || !mounted) return;
      setState(() { saveTotal = photos.length; savedCount = 0; });
      for (final (i, bytes) in photos.indexed) {
        final slot = free[i];
        setState(() => savingSlot = slot);
        await repo.saveGalleryPhoto(slot, bytes);
        saved++;
        if (!mounted) return;
        setState(() {
          savedCount = saved;
          gallery = [...gallery, ShopGalleryPhoto(slot: slot, bytes: bytes)]
            ..sort((a, b) => a.slot.compareTo(b.slot));
        });
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(saved == 1 ? 'Photo saved' : '$saved photos saved'),
      ));
    } catch (e) {
      // Photos saved before the failure stay saved.
      if (mounted) {
        setState(() => error = saved == 0
            ? 'Could not save the photos. Check your connection and try again.'
            : 'Saved $saved, but the rest could not be saved. Try adding them again.');
      }
      debugPrint('Gallery save: $e');
    } finally {
      if (mounted) setState(() { savingSlot = null; saveTotal = 0; savedCount = 0; });
    }
  }

  Future<void> removeGalleryPhoto(String slot) async {
    if (saving || savingSlot != null) return;
    setState(() { savingSlot = slot; error = null; });
    try {
      await repo.deleteGalleryPhoto(slot);
      if (!mounted) return;
      setState(() => gallery = [for (final p in gallery) if (p.slot != slot) p]);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo removed')));
    } catch (e) {
      if (mounted) setState(() => error = 'Could not remove the photo. Check your connection and try again.');
      debugPrint('Gallery remove: $e');
    } finally {
      if (mounted) setState(() => savingSlot = null);
    }
  }

  // Replace or remove a saved extra photo.
  Future<void> openGalleryPhoto(ShopGalleryPhoto photo) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: BarberColors.green),
              title: Text('Replace photo', style: barberText(15, weight: FontWeight.w700)),
              onTap: () => Navigator.pop(sheet, 'replace'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: BarberColors.red),
              title: Text('Remove photo', style: barberText(15, weight: FontWeight.w700, color: BarberColors.red)),
              onTap: () => Navigator.pop(sheet, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'replace') await addGalleryPhoto(photo.slot);
    if (choice == 'remove') await removeGalleryPhoto(photo.slot);
  }

  // The 5 extra photo slots: saved photos first, then one "Add" box.
  Widget galleryGrid() {
    final free = [
      for (final slot in ShopPhotoRepo.gallerySlots)
        if (!gallery.any((p) => p.slot == slot)) slot,
    ];
    Widget box({required Widget child, VoidCallback? onTap, String? label}) => Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: ClipRRect(borderRadius: BorderRadius.circular(14), child: child),
          ),
        );
    Widget busy() => const ColoredBox(
          color: Colors.black26,
          child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))),
        );
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: [
        for (final (i, photo) in gallery.indexed)
          box(
            label: 'Photo ${i + 1}. Replace or remove',
            onTap: savingSlot == null ? () => openGalleryPhoto(photo) : null,
            child: Stack(fit: StackFit.expand, children: [
              Image.memory(photo.bytes, fit: BoxFit.cover, key: Key('gallery-${photo.slot}')),
              if (savingSlot == photo.slot) busy(),
            ]),
          ),
        if (free.isNotEmpty)
          box(
            label: 'Add a photo',
            onTap: savingSlot == null ? addGalleryPhotos : null,
            child: Container(
              decoration: BoxDecoration(
                color: BarberColors.soft,
                border: Border.all(color: BarberColors.line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: savingSlot == free.first
                  ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add_a_photo_outlined, color: BarberColors.green),
                        const SizedBox(height: 4),
                        Text('Add', style: barberText(12.5, weight: FontWeight.w700, color: BarberColors.green)),
                      ],
                    ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentShop = shop;
    final chosen = chosenPhoto;
    return Scaffold(
      backgroundColor: BarberColors.paper,
      appBar: AppBar(title: const Text('Salon photos'), backgroundColor: BarberColors.paper),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (error != null) ...[
              Text(error!, style: barberText(13, color: BarberColors.red)),
              const SizedBox(height: 12),
            ],
            if (currentShop == null) ...[
              Text('Publish your salon location first, then add a photo.', style: barberText(15)),
              const SizedBox(height: 14),
              BarberButton(label: 'Retry', onPressed: loadShop, expand: true),
            ] else ...[
              Text(currentShop.name, style: barberText(22, weight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Add a real photo of your salon. Customers will see it on Discover and Map.',
                  style: barberText(13, color: BarberColors.muted)),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: chosen == null ? ShopPhoto(shop: currentShop)
                      : Image.memory(chosen, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 16),
              if (chosen != null)
                Text('Ready to save · ${(chosen.lengthInBytes / 1024).ceil()} KB',
                    style: barberText(12, color: BarberColors.muted)),
              BarberButton(label: 'Choose photo', icon: Icons.photo_library_outlined,
                  variant: BarberButtonVariant.secondary, expand: true,
                  onPressed: saving ? null : pickPhoto),
              const SizedBox(height: 10),
              BarberButton(label: saving ? 'Please wait...' : 'Save salon photo', expand: true,
                  onPressed: saving || chosen == null ? null : () => savePhoto(chosen)),
              if (chosen != null)
                TextButton(onPressed: saving ? null : () => setState(() => chosenPhoto = null),
                    child: const Text('Cancel selection')),
              if (currentShop.shopPhoto != null)
                TextButton(onPressed: saving ? null : () => savePhoto(null),
                    child: const Text('Remove saved photo')),
              // US33: more photos, shown on the salon's page.
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(child: Text('More photos', style: barberText(17, weight: FontWeight.w800))),
                  Text('${gallery.length} of ${ShopPhotoRepo.gallerySlots.length}',
                      style: barberText(12.5, color: BarberColors.muted)),
                ],
              ),
              const SizedBox(height: 4),
              Text('Show your chairs, your work or the street outside. Customers see these when they open your salon.',
                  style: barberText(13, color: BarberColors.muted, height: 1.35)),
              const SizedBox(height: 12),
              galleryGrid(),
            ],
          ],
        ),
      ),
    );
  }
}
