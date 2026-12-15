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

  bool _savingStatus = false;
  bool get savingStatus => _savingStatus;
  String? _statusError;
  String? get statusError => _statusError;
  int _session = 0;

  // Load the salon's bookings for one day ('yyyy-MM-dd').
  Future<void> getBookingsByDate(String barberId, String date) async {
    if (_savingStatus || _loading) return;
    final session = _session;
    setLoading(true);
    setError(null);
    try {
      final res = await _bookingRepo.getBookingsByDate(barberId, date);
      if (session == _session) _bookings = res;
    } catch (e) {
      if (session == _session) setError(e.toString());
    } finally {
      if (session == _session) setLoading(false);
    }
  }

  // Update local state only after Firebase accepts the transaction.
  Future<bool> changeStatus(String id, String status) async {
    if (_savingStatus || _loading) return false;
    final booking = _bookings.where((b) => b.id == id).firstOrNull;
    if (booking == null) return false;
    final session = _session;
    _savingStatus = true;
    _statusError = null;
    notifyListeners();
    try {
      await _bookingRepo.updateStatus(booking, status);
      if (session != _session) return false;
      booking.status = status;
      return true;
    } catch (e) {
      if (session == _session) _statusError = e.toString();
      return false;
    } finally {
      if (session == _session) {
        _savingStatus = false;
        notifyListeners();
      }
    }
  }

  // Forget the bookings on logout.
  void clear() {
    _session++;
    _bookings = [];
    _loading = false;
    _savingStatus = false;
    _statusError = null;
    _error = null;
    notifyListeners();
  }
}