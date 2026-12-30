// Splash checks the saved login while KapalBrand draws the opening animation.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../utils/authentication/auth_navigation.dart';
import '../../utils/shared/app_preferences.dart';
import '../../viewmodel/user_view_model.dart';
import '../../widgets/authentication/kapal_brand.dart';
import 'login_screen.dart';
import 'welcome_walkthrough_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // 0 to 1 reveals the logo once. 1 to 2 keeps it moving while Firebase waits.
  late final AnimationController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, upperBound: 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  // US105. Keep the first-launch walkthrough ahead of the chosen destination.
  Future<bool> _needsWelcome() async {
    try {
      return !await AppPreferences.hasCompletedWalkthrough();
    } catch (_) {
      debugPrint('Unable to read walkthrough status.');
      return false;
    }
  }

  Future<void> _start() async {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final session = context.read<UserViewModel>().restoreLogin();
    final welcome = _needsWelcome();

    if (reduced) {
      _motion.value = 1;
    } else {
      try {
        await _motion.animateTo(
          1,
          duration: const Duration(milliseconds: 1200),
        ).orCancel;
      } on TickerCanceled {
        return;
      }
      if (!mounted) return;
      _motion.repeat(min: 1, max: 2, period: const Duration(milliseconds: 2400));
    }

    // Leave as soon as both checks finish, even halfway through a gentle pulse.
    final role = await session;
    final showWelcome = await welcome;
    if (!mounted) return;
    _motion.stop();
    final frame = _motion.value;
    final home = AuthNavigation.home(context, role, const LoginScreen());
    final destination = showWelcome
        ? WelcomeWalkthroughScreen(nextScreen: home)
        : home;
    final login = destination is LoginScreen;
    final skipMotion = MediaQuery.disableAnimationsOf(context);

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: skipMotion
            ? Duration.zero
            : Duration(milliseconds: login ? 520 : 280),
        pageBuilder: (_, _, _) => destination,
        transitionsBuilder: (context, animation, _, child) {
          if (skipMotion) return child;
          if (!login) {
            return FadeTransition(opacity: animation, child: child);
          }

          // The real form slides under one green header. Keep the form mounted
          // when the moving brand hands over to AuthLayout's identical header.
          final t = Curves.easeInOutCubic.transform(animation.value);
          final insets = MediaQuery.paddingOf(context);
          final offset = 24 * (1 - t);
          final moving = animation.value < 1;
          return IgnorePointer(
            ignoring: moving,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: AppColors.authBackground,
                  child: Transform.translate(
                    offset: Offset(0, offset),
                    child: child,
                  ),
                ),
                if (moving) ...[
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: insets.top + KapalBrand.headerHeight + offset,
                    child: ColoredBox(color: AppColors.authBackground),
                  ),
                  Padding(
                    padding: EdgeInsets.only(left: insets.left, right: insets.right),
                    child: KapalBrand(top: insets.top, fold: t, frame: frame),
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
    return Scaffold(
      backgroundColor: KapalBrand.splashBackground,
      body: SafeArea(
        top: false,
        bottom: false,
        child: RepaintBoundary(
          child: KapalBrand(top: MediaQuery.paddingOf(context).top, motion: _motion),
        ),
      ),
    );
  }
}
