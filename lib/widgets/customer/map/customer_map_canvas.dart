// Displays the map tiles and markers using the passed map controller.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../constants/customer/map/customer_map_constants.dart';

// Both customer maps use the same tiles and error handling.
class CustomerMapCanvas extends StatelessWidget {
  const CustomerMapCanvas({
    super.key,
    required this.controller,
    required this.options,
    required this.onTileError,
    this.markers = const [],
    this.reloadTiles,
    this.tileKey,
  });

  final MapController controller;
  final MapOptions options;
  final ValueChanged<Object> onTileError;
  final List<Marker> markers;
  final Stream<void>? reloadTiles;
  final Key? tileKey;

  @override
  Widget build(BuildContext context) {
    // Pass the shared map controller, tile settings and markers to the map.
    return FlutterMap(
      mapController: controller,
      options: options,
      children: [
        TileLayer(
          key: tileKey,
          urlTemplate: CustomerMapConstants.tileUrl,
          userAgentPackageName: CustomerMapConstants.userAgent,
          maxNativeZoom: 19,
          reset: reloadTiles,
          evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
          errorTileCallback: (_, error, stackTrace) => onTileError(error),
        ),
        // Only draw a marker layer when there are markers to show.
        if (markers.isNotEmpty) MarkerLayer(markers: markers),
      ],
    );
  }
}