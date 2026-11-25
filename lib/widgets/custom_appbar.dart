import 'package:flutter/material.dart';

// Top bar shared by Discover, Map, Bookings and Profile
class CustomAppBar extends StatelessWidget {
  String role; // "Customer", "Barber" or "Admin" (later: from login)

  CustomAppBar({super.key, this.role = "Customer"});

  // one small chip: Customer / Barber / Admin
  Widget roleChip(String label) {
    bool isSelected = role == label;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected ? Colors.black : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isSelected ? Colors.white : Colors.grey,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "KapalTime",
                style: TextStyle(
                  color: Colors.teal,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  children: [
                    roleChip("Customer"),
                    roleChip("Barber"),
                    roleChip("Admin"),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: Colors.grey.shade300),
      ],
    );
  }
}
