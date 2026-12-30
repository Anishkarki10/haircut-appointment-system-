// Used by Admin · Home and Overview.
// Loads the totals shown on the admin dashboard.
import 'package:flutter/material.dart';

import '../model/admin_booking.dart';
import '../model/admin_no_show.dart';
import '../model/admin_stats.dart';
import '../model/barber_schedule_model.dart';
import '../model/booking_slot.dart';
import '../repo/admin_repo.dart';

// Admin overview: platform figures for the dashboard.
class AdminDashboardViewModel extends ChangeNotifier {
  final AdminRepo _adminRepo;

  AdminDashboardViewModel({required AdminRepo adminRepo}) : _adminRepo = adminRepo;

  String? _error;
  String? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  bool _loaded = false;
  bool get loaded => _loaded;

  AdminStats _stats = AdminStats.empty;
  AdminStats get stats => _stats;

  AdminAttention _attention = AdminAttention.none;
  AdminAttention get attention => _attention;

  // US38: customers who missed bookings in the last 30 days, most first.
  List<AdminNoShowCustomer> _noShows = [];
  List<AdminNoShowCustomer> get noShows => _noShows;
  int get noShowCount => _noShows.fold(0, (sum, c) => sum + c.missed.length);
  int get repeatNoShows => _noShows.where((c) => c.repeat).length;

  // The last 7 days in Nepal, oldest first, ending today.
  List<AdminDayCount> _week = [];
  List<AdminDayCount> get week => _week;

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
      final days = [for (int i = 6; i >= 0; i--) today.subtract(Duration(days: i))];
      final results = await Future.wait([
        _adminRepo.getStats(),
        _adminRepo.bookingsPerDay([for (final d in days) BarberScheduleModel.dateKey(d)]),
        _adminRepo.getAttention(BarberScheduleModel.dateKey(today)),
        _adminRepo.noShowsOn([
          for (int i = 0; i < 30; i++) BarberScheduleModel.dateKey(today.subtract(Duration(days: i))),
        ]),
      ]);
      _stats = results[0] as AdminStats;
      final counts = results[1] as List<int>;
      _attention = results[2] as AdminAttention;
      _noShows = groupNoShows(results[3] as List<AdminBooking>);
      _week = [
        for (int i = 0; i < days.length; i++) AdminDayCount(date: days[i], count: counts[i]),
      ];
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
    _stats = AdminStats.empty;
    _week = [];
    _attention = AdminAttention.none;
    _noShows = [];
    _loaded = false;
    _error = null;
  }
}
