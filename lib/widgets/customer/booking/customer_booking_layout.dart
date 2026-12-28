// Shares the panel, heading and bottom action area between booking steps.
import 'package:flutter/material.dart';
import 'package:haircut_appointment_booking_system/constants/shared/app_colors.dart';

// Keep the card styles of all three booking steps in one place.
class CustomerBookingPanel extends StatelessWidget {
  const CustomerBookingPanel({super.key, required this.child, this.step = 1});
  final Widget child;
  final int step;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(step == 3 ? 16 : 14),
      decoration: BoxDecoration(
        color: step == 1 ? AppColors.surface : null,
        gradient: step == 1 ? null : const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface, AppColors.selected],
        ),
        borderRadius: BorderRadius.circular(step == 1 ? 20 : 18),
        border: Border.all(color: AppColors.border),
        boxShadow: step == 1 ? const [
          BoxShadow(color: Color(0x0B235F46), blurRadius: 18, offset: Offset(0, 6)),
        ] : step == 3 ? const [
          BoxShadow(color: Color(0x0C235F46), blurRadius: 12, offset: Offset(0, 4)),
        ] : null,
      ),
      child: child,
    );
  }
}

class CustomerBookingHeading extends StatelessWidget {
  const CustomerBookingHeading({super.key, required this.text, this.fontSize = 18});
  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Text(text, style: TextStyle(
    fontSize: fontSize, fontWeight: FontWeight.w700, color: AppColors.text,
  ));
}

// Used for the bottom actions, or inside the list on small screens.
class CustomerBookingActions extends StatelessWidget {
  const CustomerBookingActions({super.key, required this.child, this.gradient = true});
  final Widget child;
  final bool gradient;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: BoxDecoration(
        color: gradient ? null : AppColors.surface,
        gradient: gradient ? const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.selected],
        ) : null,
        border: const Border(top: BorderSide(color: AppColors.border)),
      ),
      child: child,
    ),
  );
}

// Checks whether the booking actions need to scroll with the content.
bool customerBookingScrollActions(BuildContext context, {bool checkWidth = false}) {
  final media = MediaQuery.of(context);
  return media.viewInsets.bottom > 0 ||
      media.size.height - media.padding.vertical < 520 ||
      (checkWidth && media.size.width < 340) || media.textScaler.scale(14) > 20;
}
