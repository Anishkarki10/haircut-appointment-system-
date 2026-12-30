// Shares the rounded card style used throughout customer profile screens.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/app_colors.dart';

class CustomerProfilePanel extends StatelessWidget {
  const CustomerProfilePanel({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.margin,
  });

  final Widget child;
  final Color? color; // defaults to AppColors.surface
  final EdgeInsetsGeometry padding;
  final double radius;
  final EdgeInsetsGeometry? margin;

  @override
  // Keep the background, corner radius and padding in the shared panel.
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    margin: margin,
    decoration: BoxDecoration(
      color: color ?? AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}
