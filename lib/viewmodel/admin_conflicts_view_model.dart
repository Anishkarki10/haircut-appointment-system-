import 'package:flutter/material.dart';

import '../model/barber_schedule_model.dart';
import '../model/booking_conflict.dart';
import '../model/shared/booking_slot.dart';
import '../repo/admin_repo.dart';
import '../utils/booking_conflicts.dart';

// US #44: overlapping bookings and schedule clashes in the next 30 days.
class AdminConflictsViewModel extends ChangeNotifier {
  final AdminRepo _adminRepo;

  AdminConflictsViewModel({required AdminRepo adminRepo}) : _adminRepo = adminRepo;

  static const days = 30;

  String? _error;
  String? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  bool _loaded = false;
  bool get loaded => _loaded;

  List<BookingConflict> _conflicts = [];
  List<BookingConflict> get conflicts => _conflicts;

  // When the list was last checked, for the "no conflicts" message.
  DateTime? _checkedAt;
  DateTime? get checkedAt => _checkedAt;

  void setError(String? msg) {
    _error = msg;
    notifyListeners();
  }

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  Future<bool> load() async {
    if (loading) return false;
    setLoading(true);
    setError(null);
    try {
      final today = nepalToday();
      final dates = [
        for (var i = 0; i < days; i++) BarberScheduleModel.dateKey(today.add(Duration(days: i))),
      ];
      final bookings = await _adminRepo.activeBookingsOn(dates);
      final schedules = await _adminRepo.schedulesFor({for (final b in bookings) b.barberId});
      _conflicts = findConflicts(bookings, schedules);
      _checkedAt = DateTime.now();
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
    _conflicts = [];
    _loaded = false;
    _checkedAt = null;
    _error = null;
  }
}
