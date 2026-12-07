import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';


class BarberTodaySummary extends StatelessWidget {
  const BarberTodaySummary({
    super.key,
    required this.bookedCount,
    required this.bookedValue,
    required this.firstClient,
  });

  final int bookedCount;
  final int bookedValue;


  final String firstClient;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 8),
      decoration: BoxDecoration(color: BarberColors.green, borderRadius: BorderRadius.circular(17)),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _figure('$bookedCount', 'confirmed'),
            const VerticalDivider(color: Color(0x2EFFFFFF), width: 1),
            _figure('£$bookedValue', 'booked value'),
            const VerticalDivider(color: Color(0x2EFFFFFF), width: 1),
            _figure(firstClient, 'first client'),
          ],
        ),
      ),
    );
  }

  Widget _figure(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(value, style: barberText(19, weight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 2),
        Text(label, style: barberText(11, color: const Color(0xFFC6D9CE))),
      ],
    ),
  );
}
