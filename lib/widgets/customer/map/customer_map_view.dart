// Arranges the map, header, controls and shop preview.
import 'package:flutter/material.dart';

// Keep the map controls and preview in the same responsive layout.
class CustomerMapView extends StatelessWidget {
  const CustomerMapView({
    super.key,
    required this.buildMap,
    required this.header,
    required this.areaLabel,
    required this.locationButton,
    required this.credits,
    this.tileWarning,
    this.preview,
  });

  final Widget Function(double height) buildMap;
  final Widget header;
  final Widget areaLabel;
  final Widget locationButton;
  final Widget credits;
  final Widget? tileWarning;
  final Widget? preview;

  // Leave room for controls on short screens.
  Widget mapCanvas() {
    return LayoutBuilder(builder: (context, constraints) {
      final topInset = MediaQuery.paddingOf(context).top;
      // Adjust the map controls when the available height is small.
      final compact = constraints.maxHeight - topInset < 280;
      final map = Stack(
        children: [
          Positioned.fill(child: buildMap(constraints.maxHeight)),
          if (!compact)
            Positioned(
              top: topInset + 12, left: 14, right: 14,
              child: Column(children: [header, const SizedBox(height: 8), areaLabel]),
            ),
          Positioned(right: 14, bottom: 36, child: locationButton),
          if (tileWarning != null)
            Positioned(left: 12, right: 74, bottom: 36, child: tileWarning!),
          Positioned(left: 6, right: 6, bottom: 4, child: credits),
        ],
      );

      return Column(children: [
        if (compact)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.50),
            child: SingleChildScrollView(
              padding: EdgeInsets.only(top: topInset),
              child: Column(children: [header, areaLabel]),
            ),
          ),
        Expanded(child: map),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      // Show the preview beside the map when there is enough width.
      final wide = constraints.maxWidth >= 640;
      final card = preview;
      return Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        children: [
          Expanded(child: mapCanvas()),
          if (card != null && wide)
            SizedBox(width: 290, child: SingleChildScrollView(
              child: Padding(padding: const EdgeInsets.all(12), child: card),
            ))
          else if (card != null)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.40),
              child: SingleChildScrollView(
                child: Padding(padding: const EdgeInsets.all(12), child: card),
              ),
            ),
        ],
      );
    });
  }
}