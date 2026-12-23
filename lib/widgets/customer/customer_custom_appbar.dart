// Use the shared logo without showing the app name.
import 'package:flutter/material.dart';
import '../shared/app_logo.dart';

class CustomAppBar extends StatelessWidget {
  const CustomAppBar({
    super.key,
    this.role = 'Customer',
    this.onRoleChanged,
  });

  final String role;
  final ValueChanged<String>? onRoleChanged;

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      child: Row(
        children: [
          AppLogo(
            size: 34,
            showText: false,
          ),
        ],
      ),
    );
  }
}
