// US17–US21, US54–US56: Open the customer's Face Scan feature from Discover.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_colors.dart';
import '../../../repo/customer_face_scan_repo.dart';
import '../../../screens/customer/discover/customer_face_scan_screen.dart';
import '../../../viewmodel/customer_discover_view_model.dart';
import '../../../viewmodel/customer_face_scan_view_model.dart';
import '../../../viewmodel/user_view_model.dart';
import '../../shared/app_message.dart';

class DiscoverFaceScan extends StatelessWidget {
  const DiscoverFaceScan({super.key});

  // Reuse the current account and Discover location, but keep scan data in its own ViewModel.
  // Open the existing privacy and results screen before using the camera.
  void openFaceScan(BuildContext context) {
    final uid = context.read<UserViewModel>().userId;
    if (uid == null || uid.isEmpty) {
      AppMessage.show(context, title: 'Sign in required', message: 'Sign in to save your face scan.');
      return;
    }
    final discover = context.read<CustomerDiscoverViewModel>();
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => CustomerFaceScanViewModel(uid, CustomerFaceScanRepo())..load(),
        child: CustomerFaceScanScreen(discover: discover),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    // The curves sit behind the tile so they don't change its size or tap area.
    return Material(
      color: AppColors.brandBar,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: const _ScanCurves(),
        child: ListTile(
          onTap: () => openFaceScan(context),
          leading: const SizedBox.square(
            dimension: 32,
            child: CustomPaint(painter: _FaceLandmarks()),
          ),
          title: const Text(
            'Face Scan',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          subtitle: const Text(
            'Find your next hairstyle',
            style: TextStyle(color: Color(0xFFE0F1E9), fontSize: 13),
          ),
          trailing: const Icon(Icons.chevron_right, color: Colors.white),
        ),
      ),
    );
  }
}

// Draw the outline and landmarks on the same 32 by 32 grid as the icon.
class _FaceLandmarks extends CustomPainter {
  const _FaceLandmarks();

  @override
  void paint(Canvas canvas, Size size) {
    const points = [
      Offset(16, 2),
      Offset(6, 8),
      Offset(5, 16),
      Offset(9, 24),
      Offset(16, 30),
      Offset(23, 24),
      Offset(27, 16),
      Offset(26, 8),
    ];

    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Connect the forehead, temples, cheeks and chin.
    final face = Path()..addPolygon(points, true);

    // Add the brow line and the bridge of the nose.
    face
      ..moveTo(5, 16)
      ..lineTo(9, 12.5)
      ..lineTo(13, 13)
      ..lineTo(16, 15)
      ..lineTo(19, 13)
      ..lineTo(23, 12.5)
      ..lineTo(27, 16)
      ..moveTo(16, 2)
      ..lineTo(16, 21)
      ..moveTo(14.5, 24)
      ..lineTo(17.5, 24);
    canvas.drawPath(face, line);

    final dot = Paint()..color = Colors.white;
    for (final point in points) {
      canvas.drawCircle(point, 1.55, dot);
    }
    canvas.drawCircle(const Offset(16, 15), 1.6, dot);
    canvas.drawCircle(const Offset(16, 21), 1.2, dot);
  }

  @override
  bool shouldRepaint(_FaceLandmarks oldDelegate) => false;
}

// Keep the decoration near the arrow, even on a wider screen.
class _ScanCurves extends CustomPainter {
  const _ScanCurves();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0x22FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    // Only the top left of each oval shows inside the rounded card.
    final center = Offset(size.width + 12, size.height + 38);
    for (var i = 0; i < 6; i++) {
      final radius = 84.0 + i * 13;
      canvas.drawOval(
        Rect.fromCenter(center: center, width: radius * 2, height: radius * 1.6),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_ScanCurves oldDelegate) => false;
}