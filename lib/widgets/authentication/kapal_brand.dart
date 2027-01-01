// Draws the KapalTime brand header used by Splash and the authentication screens.
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// One drawing for the full intro, folded header and small auth pages.
class KapalBrand extends StatelessWidget {
  const KapalBrand({super.key, required this.top, this.frame = 1, this.fold = 0, this.motion})
      : compact = false;

  const KapalBrand.header({super.key, required this.top})
      : frame = 1, motion = null, fold = 1, compact = false;

  const KapalBrand.compact({super.key})
      : top = 0, frame = 1, motion = null, fold = 1, compact = true;

  final double top;
  final double frame;
  final Animation<double>? motion;
  final double fold;
  final bool compact;
  static const headerHeight = 108.0;
  static const splashBackground = Color(0xFF042F2B);

  @override
  Widget build(BuildContext context) {
    final brand = Semantics(
      image: true,
      label: 'KapalTime',
      child: SizedBox(
        width: compact ? 180 : double.infinity,
        height: compact ? 44 : fold == 1 ? top + headerHeight : double.infinity,
        child: CustomPaint(painter: _BrandPainter(top, frame, fold, compact, motion)),
      ),
    );
    // Use the smaller brand header on the authentication form.
    if (compact) return brand;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: brand,
    );
  }
}

class _BrandPainter extends CustomPainter {
  // Let the animation repaint the drawing without rebuilding the splash screen.
  _BrandPainter(this.top, this.frame, this.fold, this.compact, this.motion)
      : super(repaint: motion);

  double get time => motion?.value ?? frame;
  double get intro => math.min(time, 1.0);

  // The ends of the loop meet with the logo open and at rest.
  double get pulse {
    if (time <= 1) return 0;
    final angle = (time - 1) * math.pi * 2;
    return (1 - math.cos(angle)) * 0.5 * (1 - fold);
  }

  final double top;
  final double frame;
  final Animation<double>? motion;
  final double fold;
  final bool compact;

  double mix(double from, double to) => lerpDouble(from, to, fold)!;
  double unit(double t) => t.clamp(0.0, 1.0).toDouble();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // Draw the full splash background only for the large brand layout.
    if (!compact) _background(canvas, w, h);

    final ink = compact ? const Color(0xFF095444) : Colors.white;
    final scale = math.min(1.0, math.min(w / 280, (h - top).abs() / 320));
    final left = compact ? 0.0 : 24.0;
    final small = unit((w - left * 2) / 174);
    final center = Offset(w / 2, top + (h - top) * 0.47 - 5 * pulse * scale);
    final end = Offset(left + 19 * small, compact ? 22 : top + 35);
    // Let the icon lead and the lettering follow so their paths stay apart.
    final arc = math.sin(math.pi * fold);
    // Move the icon from the splash position to the login header during the transition.
    final icon = Offset.lerp(center - Offset(0, 43 * scale), end, fold)! -
        Offset(34 * arc * scale, 0);
    final word = Offset.lerp(
      center + Offset(0, 62 * scale),
      end + Offset(91 * small, 0),
      fold,
    )! + Offset(34 * arc * scale, 34 * arc * scale);

    final ring = Curves.easeInOut.transform(unit(intro / 0.34));
    final appear = Curves.easeOut.transform(unit((intro - 0.12) / 0.20));
    // Three cuts, each revealing three staggered letters.
    final beats = (intro - 0.30) / 0.18;
    final phase = beats >= 0 && beats < 3 ? beats % 1.0 : 0.0;
    final close = time > 1
        ? 0.52 * pulse * pulse
        : phase < 0.4
        ? Curves.easeInOut.transform(phase / 0.4)
        : 1.0 - Curves.easeInOut.transform((phase - 0.4) / 0.6);
    canvas.save();
    canvas.translate(icon.dx, icon.dy);
    canvas.scale(mix(scale * (0.7 + 0.22 * ring), small * 0.274));
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = ink;
    if (ring == 1) {
      canvas.drawCircle(Offset.zero, 64, outline);
    } else if (ring > 0) {
      canvas.drawArc(const Rect.fromLTWH(-64, -64, 128, 128),
          -math.pi / 2, math.pi * 2 * ring, false, outline);
    }
    canvas.rotate((appear - 1) * 0.55);
    final color = ink.withValues(alpha: appear);
    _arm(canvas, 1, close, color);
    _arm(canvas, -1, close, color);
    canvas.drawCircle(Offset.zero, 9, Paint()..color = color);
    canvas.drawCircle(Offset.zero, 2.5,
        Paint()..color = compact ? Colors.white : const Color(0xFF126250));
    canvas.restore();

    canvas.translate(word.dx, word.dy);
    canvas.scale(mix(0.39 * scale, 0.235 * small));
    canvas.translate(-273, -80);
    for (var i = 0; i < _letters.length; i++) {
      final t = Curves.easeOut.transform(unit((beats - 0.32 - i / 3) / 0.58));
      if (t == 0) break;
      canvas.save();
      canvas.translate(0, 14 * (1 - t));
      canvas.drawPath(_letters[i], Paint()..color = ink.withValues(alpha: t));
      canvas.restore();
    }
    canvas.restore();
  }

  // One emerald surface that folds into the authentication header.
  void _background(Canvas canvas, double w, double h) {
    final y = mix(h + 6, top + 98);
    final depth = mix(h * 0.21, 22);
    final drift = math.sin(intro * math.pi) * depth * 0.22;
    final progress = Curves.easeInOut.transform(fold);
    final edge = Path()
      ..lineTo(w, 0)
      ..lineTo(w, y - 24 * fold)
      ..cubicTo(w * .66, y - 46 * fold, w * .44, y + 26 * fold, 0, y - 4 * fold)
      ..close();
    final bounds = Rect.fromLTWH(0, 0, w, y);

    canvas.save();
    canvas.clipPath(edge);

    // Use Login's green gradient from the first frame to the folded header.
    final base = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF042F2B), Color(0xFF10604E), Color(0xFF19856B)],
      ).createShader(bounds);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), base);

    if (fold < 1) {
      _splashAtmosphere(canvas, w, h, 1 - progress);
    }
    if (fold > 0) {
      _headerWaves(canvas, w, h, y, depth, drift, progress);
    }

    canvas.restore();
  }

  // Soft mint reflections and a flowing glass ribbon frame the logo.
  void _splashAtmosphere(Canvas canvas, double w, double h, double opacity) {
    final frame = Rect.fromLTWH(0, 0, w, h);
    final light = Curves.easeInOut.transform(intro) - 0.45 * pulse;
    canvas.drawRect(
      frame,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(0.95 - light * 0.35, -0.85 + light * 0.20),
          radius: 1.10,
          colors: [
            const Color(0xFF9FE9D1).withValues(alpha: 0.42 * opacity),
            const Color(0xFF6ECDB3).withValues(alpha: 0.14 * opacity),
            const Color(0x006ECDB3),
          ],
          stops: const [0, 0.48, 1],
        ).createShader(frame),
    );

    // The low mint glow balances the upper light without distracting from the logo.
    canvas.drawRect(
      frame,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(-0.90 + light * 0.22, 0.92),
          radius: 1.08,
          colors: [
            const Color(0xFF7DDFC0).withValues(alpha: 0.36 * opacity),
            const Color(0xFF48B696).withValues(alpha: 0.12 * opacity),
            const Color(0x0048B696),
          ],
          stops: const [0, 0.50, 1],
        ).createShader(frame),
    );

    // Keep the center richer and darker so the white wordmark stands out.
    canvas.drawRect(
      frame,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.08),
          radius: 0.84,
          colors: [
            const Color(0xFF06483E).withValues(alpha: 0.32 * opacity),
            const Color(0x0006483E),
          ],
        ).createShader(frame),
    );

    final rise = (math.sin(intro * math.pi) - pulse) * h * 0.018;
    final ribbon = Path()
      ..moveTo(-w * .12, h * .84 + rise)
      ..cubicTo(w * .25, h * .92, w * .70, h * .65, w * 1.12, h * .77)
      ..lineTo(w * 1.12, h * .88)
      ..cubicTo(w * .70, h * .78, w * .30, h * 1.02, -w * .12, h * .96)
      ..close();

    // A translucent curved band, like light passing through jade glass.
    canvas.drawPath(
      ribbon,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            const Color(0xFFCBF7E9).withValues(alpha: 0.26 * opacity),
            const Color(0xFF70D9BC).withValues(alpha: 0.12 * opacity),
            const Color(0x0070D9BC),
          ],
        ).createShader(frame),
    );

    final edge = Path()
      ..moveTo(-w * .12, h * .84 + rise)
      ..cubicTo(w * .25, h * .92, w * .70, h * .65, w * 1.12, h * .77);
    canvas.drawPath(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFC6F5E5).withValues(alpha: 0.28 * opacity),
    );
  }

  // Original curves and waves from the Login and Register header.
  void _headerWaves(
      Canvas canvas,
      double w,
      double h,
      double y,
      double depth,
      double drift,
      double opacity,
      ) {
    const lineColor = Color(0x24D9FFF1);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = lineColor.withValues(alpha: lineColor.a * opacity);
    for (var i = 0; i < 5; i++) {
      final r = w * (0.42 + i * .045) + drift;
      canvas.drawCircle(Offset(w * 1.21, -w * .18), r, line);
    }

    const shades = [0x304CE4AB, 0x5263DFB1, 0x807FE3BF, 0xABE2FFF1];
    for (var i = 0; i < shades.length; i++) {
      final level = y - depth * (1.03 - i * .27);
      final wave = Path()
        ..moveTo(0, level - drift)
        ..cubicTo(w * .40, level + depth * .65, w * .64,
            level - depth * .94 + drift, w, level - depth * .43 - 22 * fold)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      final color = Color(shades[i]);
      canvas.drawPath(
        wave,
        Paint()..color = color.withValues(alpha: color.a * opacity),
      );
    }
  }

  void _arm(Canvas canvas, double side, double close, Color ink) {
    canvas.save();
    canvas.scale(side, 1);
    canvas.save();
    canvas.rotate(-0.92 * close);
    canvas.drawPath(_blade, Paint()..color = ink);
    canvas.restore();
    canvas.rotate(-0.33 * close);
    final handle = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = ink;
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

  static final _a = Path()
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

  // Keep the script available offline without a font download.
  static final _letters = [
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
    _a,
    Path()
      ..moveTo(193, 67)
      ..cubicTo(197, 55, 212, 60, 205, 74)
      ..cubicTo(230, 43, 246, 78, 224, 104)
      ..cubicTo(205, 126, 191, 103, 203, 99)
      ..cubicTo(218, 106, 225, 57, 211, 79)
      ..cubicTo(198, 93, 195, 126, 185, 151)
      ..cubicTo(180, 165, 164, 158, 169, 145)
      ..close(),
    _a.shift(const Offset(110, -1)),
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
    Path()
      ..moveTo(378, 70)
      ..cubicTo(381, 60, 397, 62, 392, 75)
      ..cubicTo(378, 112, 398, 99, 405, 72)
      ..lineTo(411, 83)
      ..cubicTo(393, 129, 356, 122, 378, 70)
      ..close()
      ..addOval(const Rect.fromLTWH(383, 42, 18, 17)),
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

  @override
  bool shouldRepaint(_BrandPainter oldDelegate) =>
      oldDelegate.motion != motion ||
          oldDelegate.frame != frame ||
          oldDelegate.fold != fold ||
          oldDelegate.top != top ||
          oldDelegate.compact != compact;
}