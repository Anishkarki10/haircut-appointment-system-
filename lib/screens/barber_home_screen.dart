import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';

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
  static const _tabs = [
    (Icons.calendar_month_outlined, 'Today'),
    (Icons.storefront_outlined, 'Services'),
    (Icons.schedule, 'Hours'),
    (Icons.person_outline, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: IndexedStack(index: index, children: _pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xF2FCFDFB),
          border: Border(top: BorderSide(color: BarberColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 70,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  InkWell(
                    onTap: () => setState(() => index = i),
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 76,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(_tabs[i].$1, size: 22, color: i == index ? BarberColors.green : const Color(0xFF8B938E)),
                          const SizedBox(height: 5),
                          Text(
                            _tabs[i].$2,
                            style: barberText(11,
                                weight: FontWeight.w700,
                                color: i == index ? BarberColors.green : const Color(0xFF8B938E)),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
