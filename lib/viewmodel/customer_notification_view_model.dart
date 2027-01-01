// Used by Customer · Discover, Notifications and Notification Settings.
// Keeps the unread badge, reminders and saved preferences in sync.
// Updates the notification inbox from appointments and review status.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../model/customer_notification.dart';
import '../model/appointment.dart';
import '../repo/customer_appointments_repo.dart';
import '../repo/customer_notification_repo.dart';
import '../repo/review_repo.dart';
import '../utils/customer/notifications/customer_notification_service.dart';

class CustomerNotificationViewModel extends ChangeNotifier {
  CustomerNotificationViewModel({required CustomerNotificationRepo notificationRepo})
      : _repo = notificationRepo;

  final CustomerNotificationRepo _repo;
  final List<CustomerNotice> _notices = [];
  final Map<String, String> _previous = {};
  final Map<String, bool> _settings = {};
  final Set<String> _unreviewed = {};
  final _reviewListeners = <String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>{};
  // Reuse CustomerReviewRepo from review_repo.dart.
  final _reviewRepo = CustomerReviewRepo();

  String? uid;
  String? error;
  String? deliveryError;
  bool loading = true;
  bool _disposed = false;
  bool _restored = false;
  bool _hasSynced = false;
  bool _defaultReminders = true, _defaultChanges = true;
  CustomerAppointmentsResult? _history;
  List<CustomerAppointment> get bookings => _history?.appointments ?? [];
  Future<void> _work = Future.value();

  // Checks if this notification type is enabled.
  bool enabled(CustomerNotificationType type) =>
      _settings[type.name] ?? (type == CustomerNotificationType.reminder
          ? _defaultReminders : type == CustomerNotificationType.review
          ? true : _defaultChanges);

  List<CustomerNotice> get notices {
    final items = _notices.where((n) => !n.dismissed &&
        (n.type != CustomerNotificationType.review ||
            (enabled(n.type) && _unreviewed.contains(n.appointmentId)))).toList();
    items.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
    return items;
  }

  int get unreadCount => notices.where((n) => !n.read).length;

  CustomerAppointment? appointment(String id) {
    for (final booking in bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  bool get isCurrent => !_disposed && uid != null &&
      FirebaseAuth.instance.currentUser?.uid == uid;

  // Notifies widgets when the notification data changes.
  void _changed() {
    if (!_disposed) notifyListeners();
  }

  // Save in order so quick settings changes cannot overwrite each other.
  Future<void> _queue(Future<void> Function() action) {
    _work = _work.then((_) async {
      if (_disposed) return;
      try {
        await action();
      } catch (_) {
        error = 'Could not save or load notifications. Please retry.';
        loading = false;
        _changed();
      }
    });
    return _work;
  }

  Future<void> _save() async {
    if (!isCurrent || !_restored) return;
    await _repo.save(uid!, {
      'settings': _settings,
      'previous': _previous,
      'notices': _notices.map((n) => n.toMap()).toList(),
      'synced': _hasSynced,
    });
  }

  // Resets and reloads the inbox for the current account.
  Future<void> _loadAccount(String account) async {
    if (uid != account) {
      final old = uid;
      if (old != null) await _clearDevice(old);
      await _stopReviewChecks();
      uid = account;
      _notices.clear();
      _unreviewed.clear();
      _previous.clear();
      _settings.clear();
      _history = null;
      _hasSynced = false;
      _restored = false;
      loading = true;
      _changed();
    }
    if (_restored) return;
    _settings.clear();
    _previous.clear();
    _notices.clear();
    final saved = await _repo.load(account);
    if (!isCurrent) return;
    _settings.addAll(Map<String, bool>.from(saved['settings'] as Map? ?? {}));
    _previous.addAll(Map<String, String>.from(saved['previous'] as Map? ?? {}));
    for (final item in (saved['notices'] as List? ?? [])) {
      _notices.add(CustomerNotice.fromMap(Map<String, dynamic>.from(item as Map)));
    }
    _hasSynced = saved['synced'] == true;
    _restored = true;
    loading = false;
  }

  // Reuse the appointment stream that Discover already has.
  Future<void> sync(String account, CustomerAppointmentsResult? history,
      {required bool reminders, required bool changes}) => _queue(() async {
    if (FirebaseAuth.instance.currentUser?.uid != account) return;
    await _loadAccount(account);
    if (!isCurrent || !_restored) return;
    final remindersChanged = _defaultReminders != reminders;
    _defaultReminders = reminders;
    _defaultChanges = changes;
    error = null;
    if (history != null && !history.isCached && history.unreadable == 0) {
      // Android may remove alarms while the app is closed. Restore them once at startup.
      final firstSync = _history == null;
      final changed = !identical(_history, history);
      _history = history;
      if (changed) {
        await _updateBookings();
      }
      if (changed || remindersChanged) {
        await _scheduleReminders(force: firstSync);
      }
      // Restart review checks that previously failed, without duplicating live listeners.
      _checkCompletedBookings();
      await _addDueReminders();
    }
    _changed();
  });

  // Adds a notice only when the matching type is enabled and it is not already saved.
  Future<void> _addNotice(CustomerNotice notice, {bool send = false}) async {
    if (!isCurrent || !enabled(notice.type) ||
        _notices.any((n) => n.id == notice.id)) {
      return;
    }
    _notices.add(notice);
    try {
      await _save();
    } catch (_) {
      _notices.remove(notice);
      rethrow;
    }
    if (send && isCurrent) {
      try {
        await NotificationService.showCustomerNotice(uid!, notice);
      } catch (_) {
        deliveryError = 'Device alerts are unavailable. Updates are still in this inbox.';
      }
    }
    _changed();
  }

  // Compares current booking states to the saved states to create updates.
  Future<void> _updateBookings() async {
    final now = DateTime.now();
    for (final booking in bookings) {
      final previous = _previous[booking.id];
      final notice = bookingNotice(booking, now, previous: previous);
      _previous[booking.id] = bookingNotificationState(booking);
      if (notice != null) {
        // Do not send a burst of old alerts on the first login.
        try {
          await _addNotice(notice, send: _hasSynced);
        } catch (_) {
          if (previous == null) {
            _previous.remove(booking.id);
          } else {
            _previous[booking.id] = previous;
          }
          rethrow;
        }
      }
      if (booking.status == 'completed') {
        _watchReview(booking, send: _hasSynced && previous?.split('|').first != 'completed');
      }
    }
    _hasSynced = true;
    await _save();
  }

  // Reuse these checks when syncing bookings or changing review settings.
  void _checkCompletedBookings() {
    for (final booking in bookings) {
      if (booking.status == 'completed') {
        _watchReview(booking, send: false);
      }
    }
  }

  // Stops the existing review listeners.
  Future<void> _stopReviewChecks() async {
    for (final listener in _reviewListeners.values) {
      // Stop the previous listener before continuing.
      await listener.cancel();
    }
    _reviewListeners.clear();
  }

  // Check the real review document before showing a prompt.
  void _watchReview(CustomerAppointment booking, {required bool send}) {
    if (_reviewListeners.containsKey(booking.id) || booking.barberId == uid) return;
    final account = uid;
    final id = '${booking.id}:review';
    _reviewListeners[booking.id] = _reviewRepo.watchBookingReview(booking.id).listen((doc) {
      if (!isCurrent || uid != account || doc.metadata.isFromCache ||
          doc.metadata.hasPendingWrites) {
        return;
      }
      _queue(() async {
        if (!isCurrent || uid != account) return;
        if (doc.exists) {
          _unreviewed.remove(booking.id);
          _notices.removeWhere((notice) => notice.id == id);
          await _save();
          await _cancelNotice(id);
          _changed();
        } else {
          _unreviewed.add(booking.id);
          await _addNotice(CustomerNotice(
            id: id, appointmentId: booking.id, type: CustomerNotificationType.review,
            title: 'How was your visit?',
            message: appointmentNotificationText(booking),
            receivedAt: DateTime.now(),
          ), send: send);
          _changed();
        }
      });
    }, onError: (Object error) {
      final failed = _reviewListeners.remove(booking.id);
      if (failed != null) unawaited(failed.cancel());
    });
  }

  // In-app reminders appear at the same time as the device reminder.
  Future<void> _addDueReminders() async {
    if (!enabled(CustomerNotificationType.reminder)) return;
    final now = DateTime.now();
    for (final booking in bookings) {
      final time = appointmentReminderTime(booking);
      if (!hasUpcomingReminder(booking, now) || time.isAfter(now)) continue;
      await _addNotice(CustomerNotice(
        id: appointmentReminderId(booking), appointmentId: booking.id,
        type: CustomerNotificationType.reminder, title: 'Appointment within 24 hours',
        message: appointmentNotificationText(booking), receivedAt: time,
      ));
    }
  }

  // Updates the local device reminder schedule.
  Future<void> _scheduleReminders({bool force = false}) async {
    if (!isCurrent || !_restored) return;
    final active = enabled(CustomerNotificationType.reminder);
    // Do not clear existing alarms while waiting for fresh bookings.
    // Turning reminders off must still cancel them when offline.
    if (active && _history == null) {
      deliveryError = 'Waiting for confirmed bookings. Connect to refresh reminders.';
      return;
    }
    try {
      await NotificationService.syncAppointmentReminders(
          uid!, bookings, active, force: force);
      deliveryError = null;
    } catch (_) {
      deliveryError = 'Could not schedule device reminders. Check notification permissions.';
    }
  }

  bool get settingsReady => isCurrent && _restored && !loading;

  // Commit all edited switches together using the same per-account inbox record.
  Future<bool> saveSettings(Map<CustomerNotificationType, bool> changes) async {
    final account = uid;
    var saved = false;
    await _queue(() async {
      if (!settingsReady || uid != account) return;
      final before = Map<String, bool>.of(_settings);
      final review = changes[CustomerNotificationType.review];
      final dismissed = <CustomerNotice>[];
      for (final entry in changes.entries) {
        _settings[entry.key.name] = entry.value;
      }
      if (review == false) {
        for (final notice in _notices) {
          if (notice.type == CustomerNotificationType.review && !notice.dismissed) {
            dismissed.add(notice);
            notice.dismissed = true;
          }
        }
      }

      try {
        await _save();
      } catch (_) {
        _settings
          ..clear()
          ..addAll(before);
        for (final notice in dismissed) {
          notice.dismissed = false;
        }
        rethrow;
      }
      if (!isCurrent || uid != account) return;
      saved = true;
      error = null;
      _changed();

      // A device scheduling failure should not undo a saved preference.
      if (changes.containsKey(CustomerNotificationType.reminder)) {
        await _scheduleReminders(force: true);
        await _addDueReminders();
      }
      for (final notice in dismissed) {
        await _cancelNotice(notice.id);
      }
      if (review == true) {
        await _stopReviewChecks();
        _checkCompletedBookings();
      }
      _changed();
    });
    return saved && isCurrent && uid == account;
  }

  // A single switch uses the same save and rollback logic as the full form.
  Future<void> setEnabled(CustomerNotificationType type, bool value) async {
    await saveSettings({type: value});
  }

  // Refresh this account's reminders after returning from phone settings.
  Future<void> refreshReminders() => _queue(() async {
    if (!isCurrent) return;
    await _scheduleReminders(force: true);
    _changed();
  });

  // Marks the selected notice as read.
  Future<void> markRead(String id) => _queue(() async {
    if (!isCurrent) return;
    for (final notice in _notices.where((n) => n.id == id)) {
      notice.read = true;
    }
    await _save();
    _changed();
  });

  // Marks every notice in the inbox as read.
  Future<void> markAllRead() => _queue(() async {
    if (!isCurrent) return;
    for (final notice in _notices) {
      notice.read = true;
    }
    await _save();
    _changed();
  });

  // Removes a notice from the visible inbox.
  Future<void> dismiss(String id) => _queue(() async {
    if (!isCurrent) return;
    for (final notice in _notices.where((n) => n.id == id)) {
      notice.dismissed = true;
      notice.read = true;
    }
    await _save();
    await _cancelNotice(id);
    _changed();
  });

  // Cancels the matching device notification.
  Future<void> _cancelNotice(String id) async {
    if (!isCurrent) return;
    try {
      await NotificationService.cancelCustomerNotice(uid!, id);
    } catch (_) {
      // The saved inbox remains correct even without device permissions.
    }
  }

  Future<void> retry() async {
    final account = uid;
    if (account == null) return;
    await sync(account, _history, reminders: _defaultReminders, changes: _defaultChanges);
    await _queue(() async {
      if (isCurrent && _history != null) await _updateBookings();
      await _scheduleReminders();
    });
    _changed();
  }

  // Clears the account's notifications from this device.
  Future<void> _clearDevice(String account) async {
    try {
      await NotificationService.clearCustomerNotices(account, _notices.map((n) => n.id));
    } catch (_) {
      // Platform notifications may be unsupported, but sign out must still work.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final listener in _reviewListeners.values) {
      unawaited(listener.cancel());
    }
    final account = uid;
    if (account != null && FirebaseAuth.instance.currentUser?.uid != account) {
      unawaited(_work.then((_) => _clearDevice(account)));
    }
    super.dispose();
  }
}
