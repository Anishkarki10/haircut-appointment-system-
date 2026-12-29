// Used by Barber · Today.
// Updates today's appointments when the barber changes a booking.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../model/booking_event.dart';
import '../model/booking_model.dart';
import '../repo/booking_repo.dart';

class BookingViewModel extends ChangeNotifier {
  BookingViewModel({required BookingRepo repo, required this.barberId}) : _repo = repo {

    _events = _repo.watchBookingEvents(barberId).listen(_applyEvent);
  }

  final BookingRepo _repo;
  final String barberId;
  late final StreamSubscription<BookingEvent> _events;

  void _applyEvent(BookingEvent e) {
    final now = DateTime.now();
    final b = e.booking;
    final isToday = b.startTime.year == now.year && b.startTime.month == now.month && b.startTime.day == now.day;
    final i = _bookings.indexWhere((x) => x.id == b.id);
    if (i != -1) {
      _bookings[i] = b;
    } else if (isToday) {
      _bookings.add(b);
    } else {
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _events.cancel();
    super.dispose();
  }

  List<BookingModel> _bookings = [];
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;


  List<BookingModel> get todayAppointments {
    final list = _bookings
        .where((b) => b.status != BookingStatus.pending && b.status != BookingStatus.cancelled)
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    return list;
  }

  Iterable<BookingModel> get _booked => todayAppointments.where((b) => b.status != BookingStatus.noShow);

  int get bookedCount => _booked.length;
  int get bookedValue => _booked.fold(0, (sum, b) => sum + b.price);
  DateTime? get firstClientTime => todayAppointments.isEmpty ? null : todayAppointments.first.startTime;

  List<BookingModel> get pendingRequests {
    final list = _bookings.where((b) => b.status == BookingStatus.pending).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    return list;
  }

  final Set<String> _busyIds = {};

  bool isBusy(String bookingId) => _busyIds.contains(bookingId);

  Future<bool> confirmRequest(String bookingId) => _changeStatus(bookingId, BookingStatus.confirmed);

  Future<bool> declineRequest(String bookingId) => _changeStatus(bookingId, BookingStatus.cancelled);

  BookingModel? get currentAppointment {
    for (final b in todayAppointments) {
      if (b.status == BookingStatus.confirmed) return b;
    }
    return null;
  }

  Future<bool> completeAppointment(String bookingId) => _changeStatus(bookingId, BookingStatus.completed);


  bool canMarkNoShow(BookingModel b) =>
      b.status == BookingStatus.confirmed && !DateTime.now().isBefore(b.startTime);


  Future<bool> markNoShow(String bookingId) async {
    final i = _bookings.indexWhere((b) => b.id == bookingId);
    if (i == -1 || !canMarkNoShow(_bookings[i])) return false;
    return _changeStatus(bookingId, BookingStatus.noShow);
  }

  Future<bool> _changeStatus(String bookingId, BookingStatus status) async {
    final i = _bookings.indexWhere((b) => b.id == bookingId);
    if (i == -1 || _busyIds.contains(bookingId)) return false;

    final previous = _bookings[i];
    _bookings[i] = previous.copyWith(status: status);
    _busyIds.add(bookingId);
    notifyListeners();

    try {
      await _repo.updateStatus(bookingId, status);
      return true;
    } catch (_) {
      final j = _bookings.indexWhere((b) => b.id == bookingId);
      if (j != -1) _bookings[j] = previous;
      return false;
    } finally {
      _busyIds.remove(bookingId);
      notifyListeners();
    }
  }

  Future<void> loadToday() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _bookings = await _repo.getBookingsForDay(barberId, DateTime.now());
    } catch (e) {
      _error = 'Could not load today\'s appointments. Pull down to try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
