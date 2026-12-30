// Used by Barber · Booking Alerts.
// Updates the alert list when bookings change.
import 'dart:async';

import 'package:flutter/material.dart';

import '../model/barber_alert.dart';
import '../model/barber_booking_model.dart';
import '../repo/barber_booking_repo.dart';
import '../utils/shared/app_preferences.dart';

// US36: live alerts for the signed-in salon. Unread means newer than the
// last time the owner opened the alerts (remembered on this phone).
class BarberAlertsViewModel extends ChangeNotifier {
  final BarberBookingRepo _bookingRepo;

  BarberAlertsViewModel({required BarberBookingRepo bookingRepo}) : _bookingRepo = bookingRepo;

  List<BarberAlert> _alerts = [];
  List<BarberAlert> get alerts => _alerts;

  String? _error;
  String? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  String? _barberId;
  DateTime? _seenAt;
  StreamSubscription<List<BarberBookingModel>>? _subscription;

  DateTime? get seenAt => _seenAt;

  bool isUnread(BarberAlert alert) => _seenAt != null && alert.at.isAfter(_seenAt!);
  int get unreadCount => _alerts.where(isUnread).length;

  // Start listening to bookings on [dates] ('yyyy-MM-dd', at most 30).
  Future<void> start(String barberId, List<String> dates) async {
    if (_barberId == barberId && _subscription != null) return;
    await stop();
    _barberId = barberId;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final seen = await AppPreferences.getAlertsSeen(barberId);
      if (seen == null) {
        // First time on this phone: older bookings are not "new".
        _seenAt = DateTime.now();
        await AppPreferences.saveAlertsSeen(barberId, _seenAt!.millisecondsSinceEpoch);
      } else {
        _seenAt = DateTime.fromMillisecondsSinceEpoch(seen);
      }
    } catch (_) {
      _seenAt = DateTime.now(); // phone storage failed: start from now
    }
    if (_barberId != barberId) return;

    _subscription = _bookingRepo.watchBookingsForDates(barberId, dates).listen(
      (bookings) {
        _alerts = alertsFromBookings(bookings);
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _loading = false;
        _error = e.toString();
        notifyListeners();
      },
    );
  }

  // Everything up to now counts as read.
  Future<void> markAllRead() async {
    final id = _barberId;
    if (id == null) return;
    _seenAt = DateTime.now();
    notifyListeners();
    try {
      await AppPreferences.saveAlertsSeen(id, _seenAt!.millisecondsSinceEpoch);
    } catch (_) {
      // Only means the badge may come back after a restart.
    }
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  // On logout: forget this salon's alerts.
  Future<void> clear() async {
    await stop();
    _barberId = null;
    _seenAt = null;
    _alerts = [];
    _error = null;
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
