// Used by Admin · Conflicts.
// Tracks overlapping bookings and the result of each conflict check.
import 'package:flutter/material.dart';

import '../model/admin_booking.dart';
import '../model/barber_schedule_model.dart';
import '../model/booking_conflict.dart';
import '../model/booking_slot.dart';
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

  // What the conflicts were worked out from, so a resolved booking can be
  // dropped and the rest checked again without another download.
  List<AdminBooking> _bookings = [];
  Map<String, BarberScheduleModel> _schedules = {};

  // Bookings being cancelled right now, so their buttons can spin.
  final Set<String> _busyIds = {};
  bool isBusy(String id) => _busyIds.contains(id);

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
      _bookings = bookings;
      _schedules = schedules;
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

  // US #85: cancel [booking] to resolve [conflict]. In an overlap the blocks
  // the other bookings on that chair hold stay taken.
  Future<bool> resolve(BookingConflict conflict, AdminBooking booking, String reason) async {
    if (_busyIds.contains(booking.id)) return false;
    _busyIds.add(booking.id);
    _error = null;
    notifyListeners();
    try {
      final keep = <int>{
        if (conflict.kind == ConflictKind.overlap)
          for (final other in conflict.bookings)
            if (other.id != booking.id && other.chair == booking.chair) ...other.blocks,
      };
      await _adminRepo.cancelBooking(booking, reason, keepBlocks: keep);
      _bookings = _bookings.where((b) => b.id != booking.id).toList();
      _conflicts = findConflicts(_bookings, _schedules);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busyIds.remove(booking.id);
      notifyListeners();
    }
  }

  void clear() {
    _bookings = [];
    _schedules = {};
    _busyIds.clear();
    _conflicts = [];
    _loaded = false;
    _checkedAt = null;
    _error = null;
  }
}
