// Used by Barber · Appointments.
// Keeps booking actions and the appointment list in sync.
import 'package:flutter/material.dart';

import '../model/barber_booking_model.dart';
import '../repo/barber_booking_repo.dart';

class BarberBookingViewModel extends ChangeNotifier {
  final BarberBookingRepo _bookingRepo;

  BarberBookingViewModel({required BarberBookingRepo bookingRepo}) : _bookingRepo = bookingRepo;

  // Every loaded booking (one day, or the next 30 days).
  List<BarberBookingModel> _bookings = [];

  // The day the salon is looking at ('yyyy-MM-dd').
  String _selectedDate = '';
  String get selectedDate => _selectedDate;

  // Bookings on the selected day, earliest first.
  List<BarberBookingModel> get bookings =>
      _bookings.where((b) => b.date == _selectedDate).toList();

  // Dates that have bookings, with how many, in date order.
  // Cancelled bookings don't count.
  Map<String, int> get bookedDates {
    final Map<String, int> counts = {};
    for (final b in _bookings) {
      if (b.status == 'cancelled') continue;
      counts[b.date] = (counts[b.date] ?? 0) + 1;
    }
    final dates = counts.keys.toList()..sort();
    return {for (final d in dates) d: counts[d]!};
  }

  void selectDate(String date) {
    if (date == _selectedDate) return;
    _selectedDate = date;
    notifyListeners();
  }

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
      if (session == _session) {
        _bookings = res;
        _selectedDate = date;
      }
    } catch (e) {
      if (session == _session) setError(e.toString());
    } finally {
      if (session == _session) setLoading(false);
    }
  }

  // Load the salon's bookings for the next days (today first).
  // Keeps the chosen day if it still has bookings, otherwise goes to today.
  Future<void> loadUpcoming(String barberId, List<String> dates) async {
    if (_savingStatus || _loading || dates.isEmpty) return;
    final session = _session;
    setLoading(true);
    setError(null);
    try {
      final res = await _bookingRepo.getBookingsForDates(barberId, dates);
      if (session == _session) {
        _bookings = res;
        final stillBooked = res.any((b) => b.date == _selectedDate && b.status != 'cancelled');
        if (!stillBooked) _selectedDate = dates.first;
      }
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

  // US37: a booking can be cancelled by the salon until it starts.
  // [now] is the current Nepal time.
  static bool canCancel(BarberBookingModel b, DateTime now) {
    if (b.status != 'confirmed' && b.status != 'pending') return false;
    final day = DateTime.tryParse(b.date);
    if (day == null) return false;
    final start = DateTime(day.year, day.month, day.day).add(Duration(minutes: b.startMinute));
    return start.isAfter(now);
  }

  // Cancel with a reason; the list changes only after Firebase accepts it.
  Future<bool> cancelBooking(String id, String reason) async {
    if (_savingStatus || _loading) return false;
    final booking = _bookings.where((b) => b.id == id).firstOrNull;
    if (booking == null) return false;
    final session = _session;
    _savingStatus = true;
    _statusError = null;
    notifyListeners();
    try {
      await _bookingRepo.cancelBooking(booking, reason);
      if (session != _session) return false;
      booking.status = 'cancelled';
      booking.cancelledBy = 'salon';
      booking.cancelReason = reason.trim();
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

  // Confirmed or pending bookings on these dates, read fresh for the Hours
  // tab's warnings. The Today list is not changed. Null if they can't be read.
  Future<List<BarberBookingModel>?> activeBookingsOn(String barberId, List<String> dates) async {
    if (dates.isEmpty) return [];
    try {
      // Firestore takes at most 30 dates per query, so ask 30 at a time.
      final res = <BarberBookingModel>[];
      for (var i = 0; i < dates.length; i += 30) {
        res.addAll(await _bookingRepo.getBookingsForDates(barberId, dates.skip(i).take(30).toList()));
      }
      return res.where((b) => b.status == 'confirmed' || b.status == 'pending').toList();
    } catch (_) {
      return null;
    }
  }

  // Past visits of the customer whose appointment is open.
  List<BarberBookingModel> _visits = [];
  bool _loadingVisits = false;
  bool get loadingVisits => _loadingVisits;
  String? _visitsError;
  String? get visitsError => _visitsError;

  // Earlier visits only: not this booking, and nothing cancelled.
  List<BarberBookingModel> pastVisits(BarberBookingModel current) => _visits
      .where((b) => b.id != current.id && b.status != 'cancelled' &&
          (b.date.compareTo(current.date) < 0 ||
              (b.date == current.date && b.startMinute < current.startMinute)))
      .toList();

  // Walk-ins have no customer account, so they have no history.
  Future<void> loadVisits(BarberBookingModel booking) async {
    _visits = [];
    _visitsError = null;
    if (booking.walkIn || booking.customerId.isEmpty) {
      notifyListeners();
      return;
    }
    final session = _session;
    _loadingVisits = true;
    notifyListeners();
    try {
      final res = await _bookingRepo.getCustomerVisits(booking.barberId, booking.customerId);
      if (session == _session) _visits = res;
    } catch (e) {
      if (session == _session) _visitsError = e.toString();
    } finally {
      if (session == _session) {
        _loadingVisits = false;
        notifyListeners();
      }
    }
  }

  bool _addingWalkIn = false;
  bool get addingWalkIn => _addingWalkIn;
  String? _walkInError;
  String? get walkInError => _walkInError;

  // Book a free chair for someone at the door. On success the walk-in is
  // added to the list straight away, so counts and the date strip update.
  Future<bool> addWalkIn({
    required String barberId,
    required DateTime date,
    required int startMinute,
    required List<String> serviceIds,
    String name = '',
    String phone = '',
    int? chair,
  }) async {
    if (_addingWalkIn || _savingStatus || _loading) return false;
    final session = _session;
    _addingWalkIn = true;
    _walkInError = null;
    notifyListeners();
    try {
      final booking = await _bookingRepo.addWalkIn(
        barberId: barberId,
        date: date,
        startMinute: startMinute,
        serviceIds: serviceIds,
        name: name,
        phone: phone,
        chair: chair,
      );
      if (session != _session) return false;
      _bookings = [..._bookings, booking];
      // Earliest day first, then earliest time.
      _bookings.sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : a.startMinute.compareTo(b.startMinute);
      });
      return true;
    } catch (e) {
      if (session == _session) _walkInError = e.toString();
      return false;
    } finally {
      if (session == _session) {
        _addingWalkIn = false;
        notifyListeners();
      }
    }
  }

  // Forget the bookings on logout.
  void clear() {
    _session++;
    _bookings = [];
    _selectedDate = '';
    _loading = false;
    _savingStatus = false;
    _statusError = null;
    _addingWalkIn = false;
    _walkInError = null;
    _error = null;
    notifyListeners();
  }
}