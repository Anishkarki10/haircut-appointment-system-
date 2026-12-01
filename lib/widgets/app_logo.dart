import '../constants/app_images.dart';
import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  double size; // width and height of the logo picture
  bool showText; // false = only the picture

  AppLogo({super.key, this.size = 44, this.showText = true});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(AppImages.logo, height: size, width: size),
        ),
        if (showText) SizedBox(width: 12),
        if (showText)
          Text(
            "KapalTime",
            style: TextStyle(
              color: Color(0xFF1F5C46),
              fontSize: 16,
              fontFamily: 'Times New Roman',
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
      ],
    );
  }
}