// Used by Admin · Bookings.
// US #87: the newest bookings across every salon, so the admin can look up
// what happened to one.
import 'package:flutter/material.dart';

import '../model/admin_booking.dart';
import '../repo/admin_repo.dart';

class AdminRecentBookingsViewModel extends ChangeNotifier {
  final AdminRepo _adminRepo;

  AdminRecentBookingsViewModel({required AdminRepo adminRepo}) : _adminRepo = adminRepo;

  static const pageSize = 30;

  String? _error;
  String? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  bool _loaded = false;
  bool get loaded => _loaded;

  List<AdminBooking> _bookings = [];
  List<AdminBooking> get bookings => _bookings;

  // Newest first. Starts again from the first page.
  Future<bool> load() async {
    if (_loading) return false;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _bookings = await _adminRepo.recentBookings(limit: pageSize);
      _loaded = true;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void clear() {
    _bookings = [];
    _loaded = false;
    _error = null;
  }
}
