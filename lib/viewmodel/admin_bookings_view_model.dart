import 'package:flutter/material.dart';

import '../model/admin_booking.dart';
import '../model/barber_schedule_model.dart';
import '../model/customer/customer_booking_slot.dart';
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

  void setError(String? msg) {
    _error = msg;
    notifyListeners();
  }

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  Future<bool> loadToday() async {
    if (loading) return false;
    setLoading(true);
    setError(null);
    try {
      _day = nepalToday();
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
    _error = null;
  }
}
