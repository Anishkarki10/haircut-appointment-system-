// Used by Barber · Hours and Staff.
// Tracks changes to the saved salon schedule.
import 'package:flutter/material.dart';

import '../model/barber_schedule_model.dart';
import '../repo/schedule_repo.dart';

/// Holds the signed-in barber's schedule for the Hours tab. Every change is
/// saved straight to Firestore; if the save fails the screen keeps showing
/// the last saved schedule, so it never shows hours customers can't see.
class ScheduleViewModel extends ChangeNotifier {
  final ScheduleRepo _scheduleRepo;
  ScheduleViewModel({required ScheduleRepo scheduleRepo}) : _scheduleRepo = scheduleRepo;

  String? _error;
  String? get error => _error;
  bool _loading = false;
  bool get loading => _loading;
  bool _saving = false;
  bool get saving => _saving;

  BarberScheduleModel? _schedule;
  BarberScheduleModel? get schedule => _schedule;

  /// True once a schedule was read (a barber who never saved gets defaults).
  bool get loaded => _schedule != null;

  void setError(String? msg) { _error = msg; notifyListeners(); }
  void setLoading(bool value) { _loading = value; notifyListeners(); }

  Future<bool> loadSchedule(String barberId) async {
    if (loading) return false;
    setLoading(true); setError(null);
    try {
      _schedule = await _scheduleRepo.getSchedule(barberId) ??
          BarberScheduleModel(barberId: barberId); // never saved: default hours
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { setLoading(false); }
  }

  /// Save a changed schedule. Only replaces the shown one once it is stored.
  // Named barbers (Profile → Barbers). Everything else is kept.
  Future<bool> saveBarbers(List<SalonBarber> barbers) async {
    final current = _schedule;
    if (current == null) return false;
    return saveSchedule(current.copyWith(barbers: barbers));
  }

  Future<bool> saveSchedule(BarberScheduleModel updated) async {
    if (_saving) return false;
    _saving = true; setError(null);
    try {
      await _scheduleRepo.saveSchedule(updated);
      _schedule = updated;
      return true;
    } catch (e) { setError(e.toString()); return false; }
    finally { _saving = false; notifyListeners(); }
  }

  /// Set one weekday's hours; `null` marks the day closed.
  Future<bool> setDayHours(String dayKey, DayHours? hours) {
    final current = _schedule;
    if (current == null) return Future.value(false);
    // A closed day can't keep breaks, so drop them with it.
    final breaks = hours == null
        ? [for (final b in current.breaks) if (b.day != dayKey) b]
        : current.breaks;
    return saveSchedule(current.copyWith(
      weeklyHours: {...current.weeklyHours, dayKey: hours},
      breaks: breaks,
    ));
  }

  void clear() { _schedule = null; _error = null; notifyListeners(); }
}
