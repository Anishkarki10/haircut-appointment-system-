import 'package:flutter/material.dart';

class FullScreenShopPhoto extends StatefulWidget {
  final ImageProvider imageProvider;

  const FullScreenShopPhoto({
    super.key,
    required this.imageProvider,
  });

  @override
  State<FullScreenShopPhoto> createState() =>
      _FullScreenShopPhotoState();
}

class _FullScreenShopPhotoState
    extends State<FullScreenShopPhoto> {
  final TransformationController _transformationController =
  TransformationController();

  // Reset the photo to its original size.
  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Shop Photo'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Reset zoom',
            onPressed: _resetZoom,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: InteractiveViewer(
          transformationController: _transformationController,
          minScale: 1.0,
          maxScale: 4.0,
          panEnabled: true,
          scaleEnabled: true,
          child: SizedBox.expand(
            child: Image(
              image: widget.imageProvider,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white54,
                        size: 48,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Unable to load shop photo',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}