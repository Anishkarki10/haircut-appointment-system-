import 'package:flutter/material.dart';
import 'screens/customer_discover.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/customer_discover.dart';
import 'barber_details_screen.dart';
import 'profile_screen.dart';
import 'screens/barber_booking_status.dart';
import 'screens/barber_edit_services.dart';
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'KapalTime',
      theme: ThemeData(
          fontFamily: 'Inter',
          appBarTheme: AppBarThemeData(
              backgroundColor: Colors.white
          )
      ),
      home:   BarberBookingStatusScreen(),
    );
  }
}