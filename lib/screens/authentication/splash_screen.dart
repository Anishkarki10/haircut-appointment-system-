// Restores the saved session, shows the first-launch walkthrough when needed and opens the next screen.
import '../../utils/shared/app_preferences.dart';
import 'welcome_walkthrough_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/shared/user_view_model.dart';

import '../../widgets/authentication/kapal_brand.dart';
import '../../utils/authentication/auth_navigation.dart';
import '../../constants/shared/app_colors.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro;

  @override
  void initState() {
    super.initState();
    // Set up the initial data or controller when this screen opens.
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    // Wait until the current frame finishes before loading or updating the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    _intro.dispose();
    super.dispose();
  }

  // Restores the saved session and finishes the splash transition.
  Future<void> _start() async {
    // Get UserViewModel from user_view_model.dart through Provider to call its actions.
    final vm = context.read<UserViewModel>();
    // Start restoring the Firebase session while the intro animation plays.
    final session = vm.restoreLogin();
    // Use the final animation frame if the device has reduced motion enabled.
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else {
      try {
        await _intro.forward().orCancel;
      } on TickerCanceled {
        return;
      }
    }

    // Wait for the saved account and role before deciding where to go.
    final role = await session;
    // The screen may have closed while waiting for an async request.
    if (!mounted) return;
    final navigator = Navigator.of(context);
    // AuthNavigation from auth_navigation.dart selects the correct home or LoginScreen.
    final home = AuthNavigation.home(context, role, const LoginScreen());
    // US105: Show the welcome walkthrough only on first launch.
    bool showWalkthrough = false;

    try {
      showWalkthrough =
      !await AppPreferences.hasCompletedWalkthrough();
    } catch (_) {
      // Continue normally if local preferences cannot be read.
      debugPrint('Unable to read walkthrough status.');
    }

    if (!mounted) return;

    // Pass the intended destination to the first-launch welcome screen.
    if (showWalkthrough) {
      navigator.pushReplacement(
        MaterialPageRoute(
          // Reuse WelcomeWalkthroughScreen from welcome_walkthrough_screen.dart.
          builder: (_) => WelcomeWalkthroughScreen(
            nextScreen: home,
          ),
        ),
      );
      return;
    }

    // Only Login uses the moving KapalBrand header transition.
    final login = home is LoginScreen;
    final reduced = MediaQuery.disableAnimationsOf(context);
    navigator.pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: reduced
            ? Duration.zero
            : Duration(milliseconds: login ? 680 : 260),
        pageBuilder: (_, _, _) => home,
        transitionsBuilder: (context, animation, _, child) {
          if (reduced) return child;
          if (!login) {
            return FadeTransition(opacity: animation, child: child);
          }

          // Keep one moving header over the real login form.
          final t = Curves.easeInOutCubic.transform(animation.value);
          final insets = MediaQuery.paddingOf(context);
          final moving = animation.status == AnimationStatus.forward;
          return IgnorePointer(
            ignoring: moving,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: AppColors.authBackground,
                  child: Transform.translate(
                    offset: Offset(0, 42 * (1 - t)),
                    child: Opacity(opacity: t, child: child),
                  ),
                ),
                if (moving) ...[
                  // Mask the static header until the moving one lands.
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: insets.top + KapalBrand.headerHeight + 42 * (1 - t),
                    child: const ColoredBox(color: Color(0xFFFCFDFB)),
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      left: insets.left,
                      right: insets.right,
                    ),
                    // Reuse KapalBrand from kapal_brand.dart.
                    child: KapalBrand(top: insets.top, fold: t),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: KapalBrand.splashBackground,
      body: SafeArea(
        top: false,
        bottom: false,
        child: AnimatedBuilder(
          animation: _intro,
          builder: (_, _) => KapalBrand(top: insets.top, intro: _intro.value),
        ),
      ),
    );
  }
}