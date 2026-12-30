import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../screens/barber_booking_alerts_screen.dart';
import '../viewmodel/barber_alerts_view_model.dart';

// US72: bell on the Today tab. A red badge shows how many alerts are new;
// tapping it opens the alerts page.
class BarberAlertsBell extends StatelessWidget {
  const BarberAlertsBell({super.key});

  // Same rounded square as the other header buttons.
  static final _shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(15),
    side: BorderSide(color: BarberColors.line),
  );

  @override
  Widget build(BuildContext context) {
    final count = context.watch<BarberAlertsViewModel>().unreadCount;
    final badge = count > 9 ? '9+' : '$count';

    // container keeps the bell its own item for screen readers, apart from
    // the greeting next to it.
    return Semantics(
      container: true,
      button: true,
      label: count == 0 ? 'Alerts' : 'Alerts, $count new',
      excludeSemantics: true,
      child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: BarberColors.surface,
              shape: _shape,
              child: InkWell(
                customBorder: _shape,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BarberBookingAlertsScreen()),
                ),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(
                    count == 0 ? Icons.notifications_none_rounded : Icons.notifications_active_outlined,
                    size: 21,
                    color: BarberColors.green,
                  ),
                ),
              ),
            ),
            if (count > 0)
              Positioned(
                top: -3,
                right: -3,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 19),
                    height: 19,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: BarberColors.red,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: BarberColors.surface, width: 2),
                    ),
                    child: Text(badge, style: barberText(10, weight: FontWeight.w800, color: BarberColors.onRed, height: 1)),
                  ),
                ),
              ),
          ],
      ),
    );
  }
}
