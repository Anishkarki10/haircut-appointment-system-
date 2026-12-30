// Used by Customer · Face Scan and My Styles.
// Saves and removes scan results and liked styles for the current account.
// US54, US55, US56: Save only this customer's styles and last scan on this device.
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/customer_face_scan_result.dart';

class CustomerFaceScanRepo {
  // A temporary directory can be passed in by the unit tests.
  CustomerFaceScanRepo({Future<Directory> Function()? directory})
      : _directory = directory ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _directory;

  // Use the UID in the file name, never a name or email address.
  Future<File> _scanFile(String uid) async {
    final directory = await _directory();
    final safeId = base64Url.encode(utf8.encode(uid));
    return File('${directory.path}/face_scans/$safeId.json');
  }

  String _stylesKey(String uid) => 'customer_my_styles_$uid';

  // Restore the last scan without taking another photo.
  Future<CustomerFaceScanResult?> loadScan(String uid) async {
    final file = await _scanFile(uid);
    if (!await file.exists()) return null;
    final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    return CustomerFaceScanResult.fromJson(json);
  }

  // Write the photo and result together. Replace the previous scan only when ready.
  Future<void> saveScan(String uid, CustomerFaceScanResult scan) async {
    final file = await _scanFile(uid);
    await file.parent.create(recursive: true);
    final pending = File('${file.path}.pending');
    try {
      await pending.writeAsString(jsonEncode(scan.toJson()), flush: true);
      await pending.rename(file.path);
    } finally {
      if (await pending.exists()) await pending.delete();
    }
  }

  // Remove both the photo and shape, including a leftover temporary save.
  Future<void> deleteScan(String uid) async {
    final file = await _scanFile(uid);
    for (final item in [file, File('${file.path}.pending')]) {
      if (await item.exists()) await item.delete();
    }
  }

  // Saved hairstyles are separate from the scan, so deleting a photo keeps them.
  Future<Set<String>> loadStyles(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_stylesKey(uid)) ?? []).toSet();
  }

  Future<void> saveStyles(String uid, Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setStringList(_stylesKey(uid), ids.toList())) {
      throw StateError('Could not save styles');
    }
  }
}
