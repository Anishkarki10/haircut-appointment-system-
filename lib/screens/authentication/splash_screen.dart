import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/shared/user_view_model.dart';
import '../../viewmodel/registration_review_view_model.dart';
import '../../viewmodel/shared/shop_view_model.dart';
import '../customer/customer_discover_screen.dart';
import '../barber_home_screen.dart';
import '../admin_home_screen.dart';

import '../../widgets/shared/kapal_brand.dart';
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
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final vm = context.read<UserViewModel>();
    final session = vm.restoreLogin();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else {
      try {
        await _intro.forward().orCancel;
      } on TickerCanceled {
        return;
      }
    }

    final role = await session;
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
                  color: const Color(0xFFFCFDFB),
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
      backgroundColor: const Color(0xFF073E36),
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
