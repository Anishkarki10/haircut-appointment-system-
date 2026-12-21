import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../constants/barber_theme.dart';
import '../repo/shop_photo_repo.dart';
import '../widgets/barber_button.dart';
import '../model/customer/customer_shop_model.dart';
import '../widgets/customer/customer_shop_photo.dart';

// A separate page for the public shop photo, not the personal profile photo.
class BarberShopPhotoScreen extends StatefulWidget {
  const BarberShopPhotoScreen({super.key});

  @override
  State<BarberShopPhotoScreen> createState() => _BarberShopPhotoScreenState();
}

class _BarberShopPhotoScreenState extends State<BarberShopPhotoScreen> {
  final repo = ShopPhotoRepo();
  final picker = ImagePicker();
  ShopModel? shop;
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
      if (!mounted) return;
      setState(() { shop = result; chosenPhoto = null; });
    } catch (e) {
      if (mounted) setState(() => error = 'Could not load your salon. Please retry.');
      debugPrint('Shop photo load: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  // Resize the chosen image before saving it in Firestore.
  Future<void> pickPhoto() async {
    if (saving) return;
    setState(() { saving = true; error = null; });
    try {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 55,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final compressed = await compressPhoto(bytes);
      if (mounted) setState(() => chosenPhoto = compressed);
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

  @override
  Widget build(BuildContext context) {
    final currentShop = shop;
    final chosen = chosenPhoto;
    return Scaffold(
      backgroundColor: BarberColors.paper,
      appBar: AppBar(title: const Text('Salon photo'), backgroundColor: BarberColors.paper),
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
            ],
          ],
        ),
      ),
    );
  }
}
