import 'package:flutter/material.dart';

class CustomerDiscoverMapButton extends StatelessWidget {
  const CustomerDiscoverMapButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.map_outlined, size: 18),
        label: const Text('Explore shops on the map'),
      ),
    );
  }
}