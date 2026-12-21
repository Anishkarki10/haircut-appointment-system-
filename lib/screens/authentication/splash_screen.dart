
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/customer/customer_user_view_model.dart';
import '../../viewmodel/registration_review_view_model.dart';
import '../../viewmodel/customer/customer_shop_view_model.dart';
import '../customer/customer_discover_screen.dart';
import '../barber_home_screen.dart';
import '../admin_home_screen.dart';

import '../../constants/customer/customer_app_colors.dart';
import '../../constants/customer/customer_app_images.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool showLogo = false;
  bool showText = false;

  @override
  void initState() {
    super.initState();
    startAnimation();
    navigate();
  }

  // Start the splash screen animation.
  Future<void> startAnimation() async {
    await Future.delayed(const Duration(milliseconds: 100));

    if (!mounted) return;

    setState(() {
      showLogo = true;
    });

    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    setState(() {
      showText = true;
    });
  }

  // Keep the three-second animation, then restore the saved login.
  Future<void> navigate() async {
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    final vm = context.read<UserViewModel>();
    final role = await vm.restoreLogin();
    if (!mounted) return;

    final navigator = Navigator.of(context);
    final reviews = context.read<RegistrationReviewViewModel>();
    final shops = context.read<ShopViewModel>();

    // Use the same logout flow as the normal login screen.
    Future<void> logout() async {
      if (await vm.signOut() && navigator.mounted) {
        reviews.clear();
        shops.clear();
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
        );
      }
    }

    Widget home = const LoginScreen();
    if (role == 'customer') {
      home = const CustomerDiscoverScreen();
    } else if (role == 'barber') {
      home = BarberHomeScreen(onLogout: logout);
    } else if (role == 'admin') {
      home = AdminHomeScreen(onLogout: logout);
    }

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) {
          return home;
        },
        transitionsBuilder:
            (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    );
  }

  // Subtle decorative background ring.
  Widget backgroundRing(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.045),
          width: 1,
        ),
      ),
    );
  }

  // Logo with fade and scale animation.
  Widget buildLogo() {
    return AnimatedOpacity(
      opacity: showLogo ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOut,
      child: AnimatedScale(
        scale: showLogo ? 1.0 : 0.80,
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        child: SizedBox(
          width: 240,
          height: 240,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Subtle rings around the logo.
              backgroundRing(240),
              backgroundRing(210),
              backgroundRing(180),

              // Original KapalTime logo.
              Image.asset(
                AppImages.logo,
                width: 140,
                height: 140,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // App name and tagline animation.
  Widget buildBranding() {
    return AnimatedOpacity(
      opacity: showText ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: showText
            ? Offset.zero
            : const Offset(0, 0.20),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'KapalTime',
              style: TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: -1.8,
                height: 1.2,
              ),
            ),

            SizedBox(height: 10),

            Text(
              'Your Style, Your Time.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppColors.secondary,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Main logo and branding section.
  Widget buildMainContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        buildLogo(),

        const SizedBox(height: 20),

        buildBranding(),
      ],
    );
  }

  // Minimal animated loading bar.
  Widget buildLoadingSection() {
    return AnimatedOpacity(
      opacity: showLogo ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 1000),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 100,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0.0,
                end: 1.0,
              ),
              duration: const Duration(milliseconds: 2800),
              curve: Curves.easeInOut,
              builder: (context, value, child) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 3,
                    backgroundColor: AppColors.primary.withValues(
                      alpha: 0.08,
                    ),
                    valueColor:
                    const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          const Text(
            'Getting things ready...',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: AppColors.secondary,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  // Main splash screen layout.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          // Keep the original splash layout on normal screens.
          if (constraints.maxHeight < 520 || MediaQuery.textScalerOf(context).scale(14) > 20) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                buildMainContent(),
                const SizedBox(height: 28),
                buildLoadingSection(),
              ]),
            );
          }
          return Stack(
            children: [
              // Centered logo and branding.
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                  ),
                  child: buildMainContent(),
                ),
              ),

              // Bottom loading section.
              Positioned(
                bottom: 45,
                left: 0,
                right: 0,
                child: buildLoadingSection(),
              ),
            ],
          );
        }),
      ),
    );
  }
}