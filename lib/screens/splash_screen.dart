import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool showLogo = false;

  @override
  void initState() {
    super.initState();
    navigate();

    // Start the logo animation after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        showLogo = true;
      });
    });
  }

  // Open login after three seconds.
  Future<void> navigate() async {
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  // Same circle used in both corners.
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

  // Logo from the shared image constants.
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

  // Fade and scale the logo and title together.
  Widget buildMainContent() {
    return AnimatedOpacity(
      opacity: showLogo ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeIn,
      child: AnimatedScale(
        scale: showLogo ? 1.0 : 0.90,
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutCubic,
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

  // Loading message at the bottom.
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

  // Splash screen layout.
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
