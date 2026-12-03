import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();

    // Animation controller
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // Smooth fade animation
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    // Smooth logo scale animation
    _scaleAnimation = Tween<double>(
      begin: 0.90,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller.forward();

    // Navigate to Login after 3 seconds
    _splashTimer = Timer(
      const Duration(seconds: 3),
          () {
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const LoginScreen(),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _controller.dispose();

    super.dispose();
  }

  // ---------------- Background Circle ----------------

  Widget backgroundCircle(double size) {
    return Container(
      width: size,
      height: size,

      decoration: BoxDecoration(
        color: AppColors.primary.withValues(
          alpha: 0.045,
        ),
        shape: BoxShape.circle,
      ),
    );
  }

  // ---------------- App Logo ----------------

  Widget buildLogo() {
    return Container(
      width: 172,
      height: 172,

      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: AppColors.surface,

        borderRadius: BorderRadius.circular(34),

        border: Border.all(
          color: AppColors.border,
        ),

        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(
              alpha: 0.06,
            ),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),

      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),

        child: Image.asset(
          AppImages.logo,

          width: double.infinity,
          height: double.infinity,

          fit: BoxFit.contain,
          alignment: Alignment.center,

          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }

  // ---------------- Main Content ----------------

  Widget buildMainContent() {
    return FadeTransition(
      opacity: _fadeAnimation,

      child: ScaleTransition(
        scale: _scaleAnimation,

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            // Logo
            buildLogo(),

            const SizedBox(height: 30),

            // App name
            const Text(
              'KapalTime',

              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: -1.2,
                height: 1.2,
              ),
            ),

            const SizedBox(height: 10),

            // App tagline
            const Text(
              'Your Style, Your Time.',

              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppColors.secondary,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- Loading Section ----------------

  Widget buildLoadingSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,

      children: [
        const SizedBox(
          width: 23,
          height: 23,

          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: AppColors.primary,

            strokeCap: StrokeCap.round,
          ),
        ),

        const SizedBox(height: 16),

        const Text(
          'Getting things ready...',

          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.secondary,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  // ---------------- Main Screen ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      body: Stack(
        children: [
          // Top decorative circle
          Positioned(
            top: -120,
            right: -100,

            child: backgroundCircle(270),
          ),

          // Bottom decorative circle
          Positioned(
            bottom: -130,
            left: -110,

            child: backgroundCircle(290),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
              ),

              child: Column(
                children: [
                  // Centered logo and app information
                  Expanded(
                    child: Center(
                      child: buildMainContent(),
                    ),
                  ),

                  // Bottom loading indicator
                  buildLoadingSection(),

                  const SizedBox(height: 42),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}