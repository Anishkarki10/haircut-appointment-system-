import 'package:flutter/foundation.dart';

import '../model/booking_model.dart';
import '../repo/booking_repo.dart';

class BookingViewModel extends ChangeNotifier {
  BookingViewModel({required BookingRepo repo, required this.barberId}) : _repo = repo;

  final BookingRepo _repo;
  final String barberId;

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
