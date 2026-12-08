import 'dart:async';

import 'package:flutter/foundation.dart';

import '../model/booking_event.dart';
import '../model/booking_notification_model.dart';
import '../repo/booking_repo.dart';


class NotificationViewModel extends ChangeNotifier {
  NotificationViewModel({required BookingRepo repo, required this.barberId}) {
    _events = repo.watchBookingEvents(barberId).listen(_onEvent);
  }

  final String barberId;
  late final StreamSubscription<BookingEvent> _events;

  bool _notifyNewRequests = true;
  bool _notifyBookingChanges = true;

  bool get notifyNewRequests => _notifyNewRequests;
  bool get notifyBookingChanges => _notifyBookingChanges;

  set notifyNewRequests(bool value) {
    _notifyNewRequests = value;
    notifyListeners();
  }

  set notifyBookingChanges(bool value) {
    _notifyBookingChanges = value;
    notifyListeners();
  }

  final List<BookingNotificationModel> _notifications = [];

  List<BookingNotificationModel> get notifications => List.unmodifiable(_notifications);

  BookingNotificationModel? get latest => _notifications.isEmpty ? null : _notifications.first;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  void _onEvent(BookingEvent e) {
    final wanted = switch (e.type) {
      BookingEventType.newRequest => _notifyNewRequests,
      BookingEventType.cancelledByCustomer => _notifyBookingChanges,
    };
    if (!wanted) return;
    _notifications.insert(0, BookingNotificationModel.fromEvent(e));
    notifyListeners();
  }

  @override
  void dispose() {
    _events.cancel();
    super.dispose();
  }
}
