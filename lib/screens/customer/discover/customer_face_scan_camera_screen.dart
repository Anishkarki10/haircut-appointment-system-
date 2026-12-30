// Used by Customer · Discover · Face Scan Camera.
// Opens the camera after consent and checks the photo before showing suggestions.
// US18, US19: Take a front-facing photo with an oval guide and check its quality.
import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../constants/app_colors.dart';
import '../../../model/customer_face_scan_result.dart';
import '../../../utils/customer/face_scan/customer_face_detector.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/shared/primary_button.dart';

class CustomerFaceScanCameraScreen extends StatefulWidget {
  // The Face Scan screen opens this only after the user accepts US17.
  const CustomerFaceScanCameraScreen({super.key});

  @override
  State<CustomerFaceScanCameraScreen> createState() => _CustomerFaceScanCameraScreenState();
}

class _CustomerFaceScanCameraScreenState extends State<CustomerFaceScanCameraScreen>
    with WidgetsBindingObserver {
  CameraController? camera;
  Future<void> closing = Future<void>.value();
  bool opening = false;
  bool scanning = false;
  bool active = true;
  bool supported = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  String? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Request the camera only after the consent screen has been accepted.
    if (supported) unawaited(openCamera());
  }

  // Reopen the camera when returning from device settings or another app.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    if (active) {
      if (mounted) setState(() {});
      if (supported && camera == null && !opening && !scanning && error == null) {
        unawaited(openCamera());
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Release the camera if the screen is no longer in the foreground.
      final old = camera;
      camera = null;
      if (old != null) closing = closeCamera(old);
      if (mounted) setState(() {});
    }
  }

  Future<void> openCamera() async {
    if (!mounted || !active || opening || camera != null || !supported) return;
    setState(() {
      opening = true;
      error = null;
    });
    var stage = 'camera list';
    try {
      await closing;
      if (!mounted || !active) return;
      final cameras = await availableCameras();
      if (!mounted || !active) return;
      final front = cameras.where((item) => item.lensDirection == CameraLensDirection.front);
      if (front.isEmpty) {
        error = 'No front camera detected. Check the device camera settings.';
        return;
      }

      // US18: Some front cameras cannot start a high resolution preview.
      for (final preset in [ResolutionPreset.high, ResolutionPreset.medium]) {
        if (!mounted || !active) return;
        stage = 'front camera ${preset.name}';
        final controller = CameraController(front.first, preset, enableAudio: false);
        try {
          await controller.initialize();
        } catch (failure) {
          await closeCamera(controller);
          // A lower resolution cannot fix denied permission.
          if (failure is CameraException && failure.code.startsWith('CameraAccess')) {
            rethrow;
          }
          if (preset == ResolutionPreset.medium) rethrow;
          if (kDebugMode) debugPrint('[US18] $stage failed: $failure');
          continue;
        }

        // The user may have closed the page while the camera was starting.
        if (!mounted || !active) {
          await closeCamera(controller);
          return;
        }
        camera = controller;
        return;
      }
    } on CameraException catch (failure) {
      if (kDebugMode) debugPrint('[US18] $stage: $failure');
      error = failure.code.startsWith('CameraAccess')
          ? 'Allow camera access in your device settings, then retry.'
          : 'Could not start $stage (${failure.code}). Close other camera apps and retry.';
    } catch (failure) {
      if (kDebugMode) debugPrint('[US18] $stage: $failure');
      error = 'Could not start $stage (${failure.runtimeType}). Restart the app and retry.';
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  // An interrupted native camera can already be closed.
  // Release the camera when the customer leaves the preview.
  Future<void> closeCamera(CameraController controller) async {
    try {
      await controller.dispose();
    } catch (_) {
      // A new controller will be created on retry.
    }
  }

  // Capture a single photo and pass it to the on-device detector.
  Future<void> takePhoto() async {
    final currentCamera = camera;
    if (currentCamera == null || scanning || !active) return;
    setState(() {
      scanning = true;
      error = null;
    });
    XFile? photo;
    CustomerFaceScanResult? result;
    try {
      photo = await currentCamera.takePicture();
      final shape = await detectCustomerFaceShape(photo.path);
      result = CustomerFaceScanResult(
        shape: shape,
        photo: await photo.readAsBytes(),
        scannedAt: DateTime.now(),
      );
    } on CustomerFaceScanException catch (exception) {
      error = exception.message;
    } catch (_) {
      error = 'Could not scan this photo. Try again with better lighting.';
    } finally {
      // The repository will save only the successful result. Delete this capture.
      if (photo != null) {
        try {
          final file = File(photo.path);
          if (await file.exists()) await file.delete();
        } catch (_) {
          error = 'Could not remove the temporary photo. Clear the app cache and retry.';
          result = null;
        }
      }
      if (mounted) setState(() => scanning = false);
    }

    // Do not save a result from a camera that was closed or interrupted.
    if (!mounted) return;
    if (result != null && active && identical(camera, currentCamera)) {
      Navigator.pop(context, result);
    } else if (active && camera == null && supported) {
      unawaited(openCamera());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final old = camera;
    camera = null;
    if (old != null) closing = closeCamera(old);
    super.dispose();
  }

  // The oval is a guide only. The detector checks the actual photo.
  Widget cameraPreview(CameraController controller) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: 300,
                  height: 300 * controller.value.aspectRatio,
                  child: CameraPreview(controller),
                ),
              ),
            ),
            const Center(
              child: FractionallySizedBox(
                widthFactor: 0.70,
                heightFactor: 0.78,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: OvalBorder(side: BorderSide(color: Colors.white, width: 3)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = camera;
    return Scaffold(
      backgroundColor: AppColors.background,
      // Reuse the same page header and primary button as other customer screens.
      body: CustomerPageBody(
        header: CustomerPageHeader(
          title: 'Take your photo',
          subtitle: 'Keep your face inside the oval',
          showBack: true,
          onBack: () => Navigator.pop(context),
        ),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            if (controller != null && controller.value.isInitialized)
              cameraPreview(controller)
            else
              Container(
                height: 280,
                decoration: BoxDecoration(color: AppColors.avatar, borderRadius: BorderRadius.circular(24)),
                alignment: Alignment.center,
                child: opening
                    ? const CircularProgressIndicator(color: AppColors.primary)
                    : const Icon(Icons.camera_front_outlined, size: 64, color: AppColors.primary),
              ),
            const SizedBox(height: 16),
            const Text('For a better scan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('• Face a light source, not a bright window behind you.\n'
                '• Look straight ahead with a neutral expression.\n'
                '• Keep your hair away from your forehead and jaw.',
                style: TextStyle(height: 1.6, color: AppColors.secondary)),
            if (!supported || error != null) ...[
              const SizedBox(height: 12),
              Text(supported ? error! : 'Face Scan requires an Android or iOS phone.',
                  style: const TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: scanning ? 'Checking your photo...' : controller == null ? 'Retry camera' : 'Take photo',
              icon: Icons.camera_alt_outlined,
              onPressed: opening || scanning || !supported || !active
                  ? null : controller == null ? openCamera : takePhoto,
            ),
          ],
        ),
      ),
    );
  }
}