// Used by Barber · Earnings.
// Refreshes the earnings summary when the reporting period changes.
// US99: the salon's earnings for today, this week and this month.
import 'package:flutter/material.dart';

import '../model/barber_booking_model.dart';
import '../model/barber_schedule_model.dart';
import '../model/earnings_summary.dart';
import '../model/booking_slot.dart';
import '../repo/barber_booking_repo.dart';

class EarningsViewModel extends ChangeNotifier {
  final BarberBookingRepo _bookingRepo;

  EarningsViewModel({required BarberBookingRepo bookingRepo, DateTime Function()? today})
      : _bookingRepo = bookingRepo,
        _today = today ?? nepalToday;

  final DateTime Function() _today;

  List<BarberBookingModel> _bookings = [];
  // The day the numbers were loaded for.
  DateTime? _loadedFor;

  EarningsPeriod _period = EarningsPeriod.today;
  EarningsPeriod get period => _period;

  bool _loading = false;
  bool get loading => _loading;

  String? _error;
  String? get error => _error;

  bool get loaded => _loadedFor != null;

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  void setError(String? value) {
    _error = value;
    notifyListeners();
  }

  void setPeriod(EarningsPeriod value) {
    if (value == _period) return;
    _period = value;
    notifyListeners();
  }

  // The dates in [period], 'yyyy-MM-dd', from its first day to today.
  List<String> datesIn(EarningsPeriod period) {
    final today = _loadedFor ?? _today();
    final start = periodStart(period, today);
    final days = today.difference(start).inDays;
    return [
      for (var i = 0; i <= days; i++) BarberScheduleModel.dateKey(start.add(Duration(days: i))),
    ];
  }

  EarningsSummary summary(EarningsPeriod period) {
    final dates = datesIn(period).toSet();
    return EarningsSummary.from(_bookings.where((b) => dates.contains(b.date)));
  }

  // Load this week and this month together: up to 37 days, so two queries
  // (each can ask for 30 dates at most).
  Future<bool> load(String barberId) async {
    if (_loading) return false;
    setLoading(true);
    setError(null);
    try {
      final today = _today();
      _loadedFor = today;
      final week = periodStart(EarningsPeriod.week, today);
      final month = periodStart(EarningsPeriod.month, today);
      final first = week.isBefore(month) ? week : month;
      final dates = [
        for (var d = first; !d.isAfter(today); d = d.add(const Duration(days: 1))) BarberScheduleModel.dateKey(d),
      ];
      final found = <BarberBookingModel>[];
      for (var i = 0; i < dates.length; i += 30) {
        final end = i + 30 < dates.length ? i + 30 : dates.length;
        found.addAll(await _bookingRepo.getBookingsForDates(barberId, dates.sublist(i, end)));
      }
      _bookings = found;
      return true;
    } catch (e) {
      _loadedFor = null;
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }
}
