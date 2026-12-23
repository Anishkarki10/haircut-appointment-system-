import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../screens/barber_booking_alerts_screen.dart';
import '../viewmodel/barber_alerts_view_model.dart';

// US72: bell on the Today tab. A red badge shows how many alerts are new;
// tapping it opens the alerts page.
class BarberAlertsBell extends StatelessWidget {
  const BarberAlertsBell({super.key});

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
              color: Colors.white.withValues(alpha: 0.9),
              shape: const CircleBorder(side: BorderSide(color: BarberColors.line)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BarberBookingAlertsScreen()),
                ),
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(
                    count == 0 ? Icons.notifications_none_rounded : Icons.notifications_active_outlined,
                    size: 20,
                    color: BarberColors.ink,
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
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Text(badge, style: barberText(10, weight: FontWeight.w800, color: Colors.white, height: 1)),
                  ),
                ),
              ),
          ],
      ),
    );
  }
}
