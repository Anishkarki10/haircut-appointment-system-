// Used by Barber · Booking History.
// Loads past appointments for the selected history view.
// US98: the salon's past bookings, newest first, 30 days at a time.
import 'package:flutter/material.dart';

import '../model/barber_booking_model.dart';
import '../model/barber_schedule_model.dart';
import '../model/booking_slot.dart';
import '../repo/barber_booking_repo.dart';

class BookingHistoryViewModel extends ChangeNotifier {
  final BarberBookingRepo _bookingRepo;

  BookingHistoryViewModel({required BarberBookingRepo bookingRepo, DateTime Function()? today})
      : _bookingRepo = bookingRepo,
        _today = today ?? nepalToday;

  final DateTime Function() _today;

  // One query asks for up to 30 dates, so the history loads a month at a time.
  static const pageDays = 30;
  // How far back the salon can look.
  static const maxDays = 365;

  // Filters: 'all', 'completed', 'noShow', 'cancelled'.
  static const filters = ['all', 'completed', 'noShow', 'cancelled'];

  List<BarberBookingModel> _bookings = [];
  int _daysLoaded = 0;
  int get daysLoaded => _daysLoaded;
  bool get hasOlder => _daysLoaded < maxDays;

  String _filter = 'all';
  String get filter => _filter;

  bool _loading = false;
  bool get loading => _loading;

  String? _error;
  String? get error => _error;

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  void setError(String? value) {
    _error = value;
    notifyListeners();
  }

  void setFilter(String value) {
    if (value == _filter) return;
    _filter = value;
    notifyListeners();
  }

  // Bookings for the chosen filter, newest day first, latest time first.
  List<BarberBookingModel> get bookings =>
      _filter == 'all' ? _bookings : _bookings.where((b) => b.status == _filter).toList();

  // How many of each, for the summary and the filter chips.
  int count(String status) =>
      status == 'all' ? _bookings.length : _bookings.where((b) => b.status == status).length;

  // Booked but never marked done or no-show.
  int get notMarked => _bookings.where((b) => b.status == 'pending' || b.status == 'confirmed').length;

  // Earlier days are history. Today only counts once a booking is finished.
  bool _isHistory(BarberBookingModel b, String todayKey) {
    if (b.date.compareTo(todayKey) < 0) return true;
    return b.date == todayKey && ['completed', 'noShow', 'cancelled'].contains(b.status);
  }

  // The first month, starting again from today.
  Future<bool> load(String barberId) async {
    _bookings = [];
    _daysLoaded = 0;
    return loadOlder(barberId);
  }

  // The next month back.
  Future<bool> loadOlder(String barberId) async {
    if (_loading || !hasOlder) return false;
    setLoading(true);
    setError(null);
    try {
      final today = _today();
      final dates = [
        for (var i = _daysLoaded; i < _daysLoaded + pageDays && i < maxDays; i++)
          BarberScheduleModel.dateKey(today.subtract(Duration(days: i))),
      ];
      final todayKey = BarberScheduleModel.dateKey(today);
      final found = await _bookingRepo.getBookingsForDates(barberId, dates);
      _bookings = [..._bookings, ...found.where((b) => _isHistory(b, todayKey))];
      _bookings.sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.startMinute.compareTo(a.startMinute);
      });
      _daysLoaded += dates.length;
      return true;
    } catch (e) {
      setError(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }
}
