// Used by Admin · Bookings.
// Keeps the current booking results and loading state.
import 'package:flutter/material.dart';

import '../model/admin_booking.dart';
import '../model/barber_schedule_model.dart';
import '../model/booking_slot.dart';
import '../repo/admin_repo.dart';

// Admin bookings tab: today's bookings across every salon.
class AdminBookingsViewModel extends ChangeNotifier {
  final AdminRepo _adminRepo;

  AdminBookingsViewModel({required AdminRepo adminRepo}) : _adminRepo = adminRepo;

  String? _error;
  String? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  bool _loaded = false;
  bool get loaded => _loaded;

  List<AdminBooking> _bookings = [];
  List<AdminBooking> get bookings => _bookings;

  DateTime _day = nepalToday();
  DateTime get day => _day;

  // US #87: the tab shows recent bookings, or one day at a time.
  bool _showRecent = true;
  bool get showRecent => _showRecent;

  void setShowRecent(bool value) {
    if (_showRecent == value) return;
    _showRecent = value;
    notifyListeners();
  }

  void setError(String? msg) {
    _error = msg;
    notifyListeners();
  }

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  bool get isToday => _day == nepalToday();

  Future<bool> loadToday() => loadDay(nepalToday());

  // The day before or after the one shown.
  Future<bool> moveDays(int days) => loadDay(_day.add(Duration(days: days)));

  // US #81: any day's bookings, e.g. a bar tapped on the weekly chart.
  Future<bool> loadDay(DateTime day) async {
    if (loading) return false;
    _day = DateTime.utc(day.year, day.month, day.day);
    setLoading(true);
    setError(null);
    try {
      _bookings = await _adminRepo.bookingsOn(BarberScheduleModel.dateKey(_day));
      _loaded = true;
      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  void clear() {
    _bookings = [];
    _loaded = false;
    _showRecent = true;
    _error = null;
  }
}
