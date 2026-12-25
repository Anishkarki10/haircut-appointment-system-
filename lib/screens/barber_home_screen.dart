import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../widgets/barber_bottom_nav.dart';

import 'barber_booking_status.dart';
import 'barber_edit_services.dart';
import 'barber_hours.dart';
import 'barber_profile_screen.dart';


class BarberHomeScreen extends StatefulWidget {
  const BarberHomeScreen({super.key, this.onLogout});


  final VoidCallback? onLogout;

  @override
  State<BarberHomeScreen> createState() => _BarberHomeScreenState();
}

class _BarberHomeScreenState extends State<BarberHomeScreen> {
  int index = 0;

  late final List<Widget> _pages = [
    const BarberBookingStatusScreen(),
    const BarberEditServicesScreen(),
    const BarberHoursScreen(),
    BarberProfileScreen(onLogout: widget.onLogout),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: IndexedStack(index: index, children: _pages),
      // Hide the bar while typing, like the customer screens do.
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : BarberBottomNav(currentIndex: index, onTap: (i) => setState(() => index = i)),
    );
  }
}
