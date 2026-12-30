// Used by Customer · Face Scan and My Styles.
// Coordinates scan results and the customer's saved suggestions.
// US19, US54, US55, US56: Keep the scan and saved styles state outside the screen.
import 'package:flutter/foundation.dart';

import '../model/customer_face_scan_result.dart';
import '../repo/customer_face_scan_repo.dart';

class CustomerFaceScanViewModel extends ChangeNotifier {
  CustomerFaceScanViewModel(this.uid, this.repo);

  final String uid;
  final CustomerFaceScanRepo repo;
  CustomerFaceScanResult? lastScan;
  Set<String> savedIds = {};
  bool loading = true;
  bool saving = false;
  String? scanError;
  String? stylesError;
  bool _disposed = false;

  void _update() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // Load the two parts separately so a damaged scan does not hide My Styles.
  Future<void> load() async {
    loading = true;
    scanError = null;
    stylesError = null;
    _update();
    try {
      lastScan = await repo.loadScan(uid);
    } catch (_) {
      scanError = 'Could not read the last scan. You can delete it or scan again.';
    }
    try {
      savedIds = await repo.loadStyles(uid);
    } catch (_) {
      stylesError = 'Could not load your saved styles.';
    }
    loading = false;
    _update();
  }

  // Only change what the customer sees after saving has succeeded.
  Future<bool> saveScan(CustomerFaceScanResult scan) async {
    if (saving || loading) return false;
    saving = true;
    _update();
    try {
      await repo.saveScan(uid, scan);
      lastScan = scan;
      scanError = null;
      return true;
    } catch (_) {
      scanError = 'Could not save your scan. Please try again.';
      return false;
    } finally {
      saving = false;
      _update();
    }
  }

  Future<bool> deleteScan() async {
    if (saving || loading) return false;
    saving = true;
    _update();
    try {
      await repo.deleteScan(uid);
      lastScan = null;
      scanError = null;
      return true;
    } catch (_) {
      scanError = 'Could not delete the scan. Please try again.';
      return false;
    } finally {
      saving = false;
      _update();
    }
  }

  // Toggle one heart and save the new list before updating the screen.
  Future<bool> toggleStyle(String id) async {
    if (saving || loading || stylesError != null) return false;
    saving = true;
    _update();
    try {
      final ids = {...savedIds};
      if (!ids.remove(id)) ids.add(id);
      await repo.saveStyles(uid, ids);
      savedIds = ids;
      return true;
    } catch (_) {
      return false;
    } finally {
      saving = false;
      _update();
    }
  }
}
