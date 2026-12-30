// Used by Admin · Bookings.
// US #87: the newest bookings across every salon, so the admin can look up
// what happened to one.
import 'package:flutter/material.dart';

import '../model/admin_booking.dart';
import '../repo/admin_repo.dart';
import '../utils/booking_number.dart';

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

  // Statuses the list can be narrowed to, in the order they are offered.
  static const statuses = ['confirmed', 'pending', 'completed', 'cancelled', 'noShow'];

  String? _status; // null shows every status
  String? get status => _status;

  void setStatus(String? status) {
    _status = status;
    notifyListeners();
  }

  String _query = '';
  String get query => _query;

  void search(String text) {
    _query = text.trim();
    notifyListeners();
  }

  // The loaded bookings that fit the search and the chosen status.
  List<AdminBooking> get visible => [
        for (final b in _bookings)
          if ((_status == null || b.status == _status) && b.matches(_query)) b,
      ];

  bool _loadingMore = false;
  bool get loadingMore => _loadingMore;

  bool _hasMore = false;
  bool get hasMore => _hasMore;

  // Newest first. Starts again from the first page.
  Future<bool> load() async {
    if (_loading || _loadingMore) return false;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _bookings = await _adminRepo.recentBookings(limit: pageSize);
      _hasMore = _bookings.length == pageSize;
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

  // The page of bookings made before the oldest one shown.
  Future<bool> loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return false;
    _loadingMore = true;
    _error = null;
    notifyListeners();
    try {
      final page = await _adminRepo.recentBookings(before: _bookings.last.createdAt, limit: pageSize);
      final shown = {for (final b in _bookings) b.id};
      final older = [for (final b in page) if (!shown.contains(b.id)) b];
      _bookings = [..._bookings, ...older];
      _hasMore = page.length == pageSize && older.isNotEmpty;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  bool _finding = false;
  bool get finding => _finding;

  // A full reference can be looked up however old the booking is.
  bool get canFind => isBookingReference(_query) && !_bookings.any((b) => b.id == _query);

  // The booking with the reference that was typed, or null when there is
  // none or it couldn't be checked (then [error] says why).
  Future<AdminBooking?> find() async {
    if (_finding || !canFind) return null;
    _finding = true;
    _error = null;
    notifyListeners();
    try {
      return await _adminRepo.findBooking(_query);
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _finding = false;
      notifyListeners();
    }
  }

  void clear() {
    _bookings = [];
    _status = null;
    _query = '';
    _hasMore = false;
    _loaded = false;
    _error = null;
  }
}
