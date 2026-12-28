// US54, US55, US56: Check local saving, account separation, recovery and deletion.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:haircut_appointment_booking_system/model/customer/face_scan/customer_face_scan_result.dart';
import 'package:haircut_appointment_booking_system/repo/customer/face_scan/customer_face_scan_repo.dart';
import 'package:haircut_appointment_booking_system/viewmodel/customer/face_scan/customer_face_scan_view_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late CustomerFaceScanRepo repo;
  final scan = CustomerFaceScanResult(
    shape: CustomerFaceShape.oval,
    photo: Uint8List.fromList([1, 2, 3]),
    scannedAt: DateTime(2026, 12, 28),
  );

  // Use temporary files so tests never touch a real customer's photo.
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('face_scan_test_');
    repo = CustomerFaceScanRepo(directory: () async => directory);
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('restores the last photo and result only for the same UID', () async {
    expect(await repo.loadScan('customer-a'), isNull);
    await repo.saveScan('customer-a', scan);
    final result = await repo.loadScan('customer-a');
    expect(result?.shape, scan.shape);
    expect(result?.photo, scan.photo);
    expect(result?.scannedAt, scan.scannedAt);
    expect(await repo.loadScan('customer-b'), isNull);
  });

  test('replaces the last scan instead of creating a photo history', () async {
    await repo.saveScan('customer-a', scan);
    final replacement = CustomerFaceScanResult(
      shape: CustomerFaceShape.square,
      photo: Uint8List.fromList([4, 5, 6]),
      scannedAt: scan.scannedAt.add(const Duration(days: 1)),
    );
    await repo.saveScan('customer-a', replacement);
    expect((await repo.loadScan('customer-a'))?.shape, CustomerFaceShape.square);
    expect(await directory.list(recursive: true).where((item) => item is File).length, 1);
  });

  // Deleting a scan should not accidentally delete another account's photo or My Styles.
  test('deletes the photo and result but keeps saved styles', () async {
    await repo.saveScan('customer-a', scan);
    await repo.saveScan('customer-b', scan);
    await repo.saveStyles('customer-a', {'crew_cut'});
    await repo.deleteScan('customer-a');
    expect(await repo.loadScan('customer-a'), isNull);
    expect(await repo.loadScan('customer-b'), isNotNull);
    expect(await repo.loadStyles('customer-a'), {'crew_cut'});
    expect(await repo.loadStyles('customer-b'), isEmpty);
    expect(await directory.list(recursive: true).where((item) => item is File).length, 1);
  });

  test('ViewModel restores scans and toggles a saved style', () async {
    await repo.saveScan('customer-a', scan);
    final vm = CustomerFaceScanViewModel('customer-a', repo);
    addTearDown(vm.dispose);
    await vm.load();
    expect(vm.lastScan?.shape, CustomerFaceShape.oval);
    expect(await vm.toggleStyle('quiff'), isTrue);
    expect(await repo.loadStyles('customer-a'), {'quiff'});
    expect(await vm.toggleStyle('quiff'), isTrue);
    expect(await repo.loadStyles('customer-a'), isEmpty);
    expect(await vm.deleteScan(), isTrue);
    expect(vm.lastScan, isNull);
  });
}
