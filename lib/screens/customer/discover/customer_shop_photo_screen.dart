// Used by Customer · Discover · Shop Photo.
// Displays the selected shop photo at full size.
// Displays a shop photo full screen with zoom and image retry.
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

  int _imageVersion = 0;
  bool _retrying = false;

  // Returns the photo to its original zoom level.
  // Return the picture to its starting scale before the next zoom.
  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
  }

  // Reload the photo if it failed to load.
  Future<void> _retryImage() async {
    if (_retrying) return;

    setState(() {
      _retrying = true;
    });

    try {
      await widget.imageProvider.evict();
    } catch (_) {
      // Attempt to reload even if removing the cached image fails.
    }

    // The screen may have closed while waiting for an async request.
    if (!mounted) return;

    _resetZoom();

    setState(() {
      _imageVersion++;
      _retrying = false;
    });
  }

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    _transformationController.dispose();
    super.dispose();
  }

  // Displays the photo loading state.
  Widget _loadingIndicator({double? progress}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            value: progress,
            color: Colors.white,
            strokeWidth: 2.5,
          ),
          const SizedBox(height: 14),
          const Text(
            'Loading photo...',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // Displays the failed photo load and retry option.
  Widget _errorState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.broken_image_outlined,
            color: Colors.white54,
            size: 48,
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to load shop photo',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _retrying ? null : _retryImage,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(
                color: Colors.white54,
              ),
            ),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(
              _retrying ? 'Retrying...' : 'Try again',
            ),
          ),
        ],
      ),
    );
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
              key: ValueKey(_imageVersion),
              image: widget.imageProvider,
              fit: BoxFit.contain,
              frameBuilder: (
                  context,
                  child,
                  frame,
                  wasSynchronouslyLoaded,
                  ) {
                if (wasSynchronouslyLoaded || frame != null) {
                  return child;
                }

                return _loadingIndicator();
              },
              loadingBuilder: (
                  context,
                  child,
                  loadingProgress,
                  ) {
                if (loadingProgress == null) {
                  return child;
                }

                final total =
                    loadingProgress.expectedTotalBytes;

                final progress = total != null && total > 0
                    ? (loadingProgress.cumulativeBytesLoaded /
                    total)
                    .clamp(0.0, 1.0)
                    .toDouble()
                    : null;

                return _loadingIndicator(
                  progress: progress,
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return _errorState();
              },
            ),
          ),
        ),
      ),
    );
  }
}