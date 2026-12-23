import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/shared/user_view_model.dart';
import '../../viewmodel/registration_review_view_model.dart';
import '../../viewmodel/shared/shop_view_model.dart';
import '../customer/customer_discover_screen.dart';
import '../barber_home_screen.dart';
import '../admin_home_screen.dart';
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
      duration: const Duration(milliseconds: _SplashArt.totalMs),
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
    // Restore the session while the intro plays.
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

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 380),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Semantics(
            label: 'KapalTime',
            image: true,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: const Size(240, 224),
                    painter: _SplashArt(_intro),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashArt extends CustomPainter {
  _SplashArt(this.animation) : super(repaint: animation);

  final Animation<double> animation;
  static const ink = Color(0xFF095444);
  static const startMs = 800;
  static const snipMs = 260;
  static const totalMs = startMs + 9 * snipMs + 520;

  double _progress(double value) => value.clamp(0.0, 1.0).toDouble();

  @override
  void paint(Canvas canvas, Size size) {
    final ms = animation.value * totalMs;
    final ring = Curves.easeInOutCubic.transform(_progress(ms / 800));
    final enter = Curves.easeOutCubic.transform(_progress((ms - 300) / 500));
    final beats = (ms - startMs) / snipMs;

    canvas.save();
    canvas.translate(size.width / 2, 72);
    canvas.scale(0.84 + 0.16 * ring);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = ink;
    const circle = Rect.fromLTWH(-64, -64, 128, 128);
    if (ring == 1) {
      canvas.drawCircle(Offset.zero, 64, outline);
    } else if (ring > 0) {
      canvas.drawArc(circle, -math.pi / 2, math.pi * 2 * ring, false, outline);
    }

    // Each beat closes the blades, then opens them to the logo position.
    final phase = beats >= 0 && beats < _letters.length ? beats % 1.0 : 0.0;
    final close = phase < 0.4
        ? Curves.easeInOut.transform(phase / 0.4)
        : 1 - Curves.easeInOut.transform((phase - 0.4) / 0.6);
    canvas.scale(0.70 + 0.30 * enter);
    canvas.rotate((enter - 1) * 0.5);
    final color = ink.withValues(alpha: enter);
    _drawArm(canvas, 1, close, color);
    _drawArm(canvas, -1, close, color);
    canvas.drawCircle(Offset.zero, 9, Paint()..color = color);
    canvas.drawCircle(Offset.zero, 2.5, Paint()..color = Colors.white);
    canvas.restore();

    // Reserve the complete word width so earlier letters never jump.
    canvas.save();
    canvas.translate(size.width / 2 - 109.2, 155);
    canvas.scale(0.40);
    for (var i = 0; i < _letters.length; i++) {
      final reveal = _progress((beats - i - 0.4) / 0.82);
      if (reveal == 0) break;
      final t = Curves.easeOutCubic.transform(reveal);
      canvas.save();
      canvas.translate(0, 12 * (1 - t));
      canvas.drawPath(_letters[i], Paint()..color = ink.withValues(alpha: t));
      canvas.restore();
    }
    canvas.restore();
  }

  // Both halves share the same hinge.
  void _drawArm(Canvas canvas, double side, double close, Color color) {
    canvas.save();
    canvas.scale(side, 1);
    canvas.save();
    canvas.rotate(-0.92 * close);
    canvas.drawPath(_blade, Paint()..color = color);
    canvas.restore();
    // Shorter handle travel keeps the finger rings from crossing.
    canvas.rotate(-0.33 * close);
    final handle = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawLine(Offset.zero, const Offset(-15, 19), handle);
    canvas.drawCircle(const Offset(-21, 26), 10.5, handle);
    canvas.restore();
  }

  static final _blade = Path()
    ..moveTo(-4, 4)
    ..lineTo(-5, -5)
    ..lineTo(44, -34)
    ..quadraticBezierTo(46, -35, 45, -32)
    ..lineTo(7, 4)
    ..close();

  // Hand-drawn script outlines. Even-odd filling keeps the loops open.
  static final List<Path> _letters = [
    // K
    Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(48, 72)
      ..cubicTo(16, 86, 13, 42, 56, 17)
      ..cubicTo(95, -6, 118, 7, 102, 48)
      ..lineTo(90, 75)
      ..cubicTo(117, 60, 144, 27, 148, 13)
      ..cubicTo(151, 4, 168, 12, 158, 32)
      ..cubicTo(148, 52, 114, 77, 91, 85)
      ..cubicTo(112, 103, 135, 142, 163, 129)
      ..cubicTo(174, 124, 164, 151, 143, 151)
      ..cubicTo(112, 151, 97, 107, 82, 94)
      ..cubicTo(39, 201, -35, 135, 50, 87)
      ..quadraticBezierTo(61, 81, 71, 79)
      ..cubicTo(78, 60, 97, 14, 86, 18)
      ..cubicTo(62, 20, 30, 58, 48, 72)
      ..close()
      ..moveTo(66, 89)
      ..cubicTo(12, 110, 13, 179, 66, 89)
      ..close(),
    _a(0, 0),
    // p
    Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(193, 67)
      ..cubicTo(197, 55, 212, 60, 205, 74)
      ..cubicTo(230, 43, 246, 78, 224, 104)
      ..cubicTo(205, 126, 191, 103, 203, 99)
      ..cubicTo(218, 106, 225, 57, 211, 79)
      ..cubicTo(198, 93, 195, 126, 185, 151)
      ..cubicTo(180, 165, 164, 158, 169, 145)
      ..close(),
    _a(110, -1),
    // l
    Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(283, 90)
      ..cubicTo(282, 55, 301, 7, 317, 20)
      ..cubicTo(331, 31, 309, 72, 296, 86)
      ..cubicTo(296, 109, 317, 98, 325, 79)
      ..cubicTo(329, 72, 334, 79, 327, 90)
      ..cubicTo(311, 122, 283, 120, 283, 90)
      ..close()
      ..moveTo(296, 73)
      ..cubicTo(305, 21, 326, 12, 296, 73)
      ..close(),
    // T
    Path()
      ..moveTo(369, 27)
      ..quadraticBezierTo(338, 39, 336, 53)
      ..cubicTo(327, 63, 315, 42, 336, 27)
      ..cubicTo(361, 6, 432, -8, 438, 26)
      ..quadraticBezierTo(439, 35, 432, 29)
      ..quadraticBezierTo(420, 15, 385, 22)
      ..cubicTo(373, 49, 352, 98, 354, 130)
      ..cubicTo(352, 139, 331, 139, 333, 121)
      ..quadraticBezierTo(336, 84, 369, 27)
      ..close(),
    // i
    Path()
      ..addOval(const Rect.fromLTWH(383, 42, 18, 17))
      ..moveTo(378, 70)
      ..cubicTo(381, 60, 397, 62, 392, 75)
      ..cubicTo(378, 112, 398, 99, 405, 72)
      ..lineTo(411, 83)
      ..cubicTo(393, 129, 356, 122, 378, 70)
      ..close(),
    // m
    Path()
      ..moveTo(405, 66)
      ..cubicTo(408, 56, 425, 59, 417, 74)
      ..cubicTo(431, 51, 447, 54, 443, 71)
      ..cubicTo(456, 48, 476, 51, 471, 70)
      ..cubicTo(463, 103, 473, 91, 480, 80)
      ..lineTo(482, 94)
      ..cubicTo(465, 116, 448, 107, 455, 82)
      ..cubicTo(462, 56, 444, 81, 441, 98)
      ..cubicTo(438, 110, 422, 105, 427, 90)
      ..cubicTo(437, 54, 419, 80, 414, 104)
      ..cubicTo(411, 114, 397, 110, 400, 98)
      ..close(),
    // e
    Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(491, 88)
      ..cubicTo(492, 110, 518, 102, 527, 77)
      ..cubicTo(530, 70, 542, 81, 531, 96)
      ..cubicTo(510, 130, 470, 124, 475, 87)
      ..cubicTo(480, 45, 519, 43, 516, 65)
      ..quadraticBezierTo(515, 81, 491, 88)
      ..close()
      ..moveTo(492, 78)
      ..cubicTo(500, 49, 518, 63, 492, 78)
      ..close(),
  ];

  static Path _a(double x, double y) {
    final letter = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(166, 67)
      ..cubicTo(175, 61, 180, 69, 175, 79)
      ..cubicTo(166, 106, 183, 101, 193, 67)
      ..lineTo(195, 86)
      ..cubicTo(186, 112, 158, 124, 158, 97)
      ..cubicTo(142, 126, 116, 115, 129, 85)
      ..cubicTo(138, 64, 156, 56, 166, 67)
      ..close()
      ..moveTo(160, 77)
      ..cubicTo(161, 59, 133, 98, 144, 99)
      ..quadraticBezierTo(151, 98, 160, 77)
      ..close();
    return letter.shift(Offset(x, y));
  }

  @override
  bool shouldRepaint(_SplashArt oldDelegate) =>
      oldDelegate.animation != animation;
}
