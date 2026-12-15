import 'package:flutter/material.dart';

import '../model/barber_booking_model.dart';
import '../repo/barber_booking_repo.dart';

class BarberBookingViewModel extends ChangeNotifier {
  final BarberBookingRepo _bookingRepo;

  BarberBookingViewModel({required BarberBookingRepo bookingRepo}) : _bookingRepo = bookingRepo;

  List<BarberBookingModel> _bookings = [];
  List<BarberBookingModel> get bookings => _bookings;

  bool _loading = false;
  bool get loading => _loading;

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  String? _error;
  String? get error => _error;

  void setError(String? value) {
    _error = value;
    notifyListeners();
  }

  // Load the salon's bookings for one day ('yyyy-MM-dd').
  Future<void> getBookingsByDate(String barberId, String date) async {
    setLoading(true);
    setError(null);
    try {
      final res = await _bookingRepo.getBookingsByDate(barberId, date);
      _bookings = res;
    } on Exception catch (e) {
      setError(e.toString());
    } finally {
      setLoading(false);
    }
  }

  // Change a booking's status on this phone only. The booking rules do not
  // let the salon save a status to Firebase yet.
  void changeStatus(String id, String status) {
    for (int i = 0; i < _bookings.length; i++) {
      if (_bookings[i].id == id) {
        _bookings[i].status = status;
      }
    }
    notifyListeners();
  }

  // Forget the bookings on logout.
  void clear() {
    _bookings = [];
    _error = null;
    notifyListeners();
  }
}
