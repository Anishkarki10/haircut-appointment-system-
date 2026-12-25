
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  static const Color primaryGreen = Color(0xFF075B46);

  static const String reviewChannelId = 'review_reminders';

  // Initialize notifications system
  static Future<void> initialize() async {
    tz.initializeTimeZones();

    tz.setLocalLocation(
      tz.getLocation('Asia/Kathmandu'),
    );

    const androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings();

    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings: initializationSettings,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // Generate a stable notifications ID from appointment ID
  static int _generateNotificationId(String appointmentId) {
    const int prime = 31;
    int hash = 0;

    for (final code in appointmentId.codeUnits) {
      hash = (hash * prime + code) & 0x7fffffff;
    }

    return hash == 0 ? 1 : hash;
  }

  // Check whether review notifications are enabled
  static Future<bool> _isReviewReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool('reviewReminders') ?? true;
  }

  // Schedule review reminder
  static Future<void> scheduleReviewReminder({
    required String appointmentId,
    required String barberName,
    required DateTime completedAt,
  }) async {

    final enabled = await _isReviewReminderEnabled();

    if (!enabled) return;

    final reminderTime = completedAt.add(
      const Duration(hours: 1),
    );

    if (!reminderTime.isAfter(DateTime.now())) return;

    final notificationId =
    _generateNotificationId(appointmentId);

    const androidDetails = AndroidNotificationDetails(
      reviewChannelId,
      'Review Reminders',
      channelDescription:
      'Reminders to review completed haircut appointments',
      importance: Importance.high,
      priority: Priority.high,
      color: primaryGreen,
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(
        'Your haircut appointment is complete. '
            'Share your experience and help others choose their barber!',
      ),
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _notifications.zonedSchedule(
      id: notificationId,
      title: 'How Was Your Haircut?',
      body:
      'Your appointment with $barberName is complete. '
          'Leave a review on Kapal Time!',
      scheduledDate: tz.TZDateTime.from(
        reminderTime,
        tz.local,
      ),
      notificationDetails: notificationDetails,
      androidScheduleMode:
      AndroidScheduleMode.inexactAllowWhileIdle,
      payload: appointmentId,
    );

    // Save scheduled notifications ID
    final prefs = await SharedPreferences.getInstance();

    final notificationIds =
        prefs.getStringList('reviewNotificationIds') ?? [];

    if (!notificationIds.contains(notificationId.toString())) {
      notificationIds.add(notificationId.toString());

      await prefs.setStringList(
        'reviewNotificationIds',
        notificationIds,
      );
    }
  }

  // Cancel review reminder after review submission
  static Future<void> cancelReviewReminder(
      String appointmentId,
      ) async {

    final notificationId =
    _generateNotificationId(appointmentId);

    await _notifications.cancel(
      id: notificationId,
    );

    final prefs = await SharedPreferences.getInstance();

    final notificationIds =
        prefs.getStringList('reviewNotificationIds') ?? [];

    notificationIds.remove(notificationId.toString());

    await prefs.setStringList(
      'reviewNotificationIds',
      notificationIds,
    );
  }

  // Cancel all pending review reminders
  static Future<void> cancelAllReviewReminders() async {

    final prefs = await SharedPreferences.getInstance();

    final notificationIds =
        prefs.getStringList('reviewNotificationIds') ?? [];

    for (final id in notificationIds) {
      final notificationId = int.tryParse(id);

      if (notificationId != null) {
        await _notifications.cancel(
          id: notificationId,
        );
      }
    }

    await prefs.setStringList(
      'reviewNotificationIds',
      [],
    );
  }

  // Enable or disable review reminders
  static Future<void> setReviewReminders(
      bool enabled,
      ) async {

    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(
      'reviewReminders',
      enabled,
    );

    if (!enabled) {
      await cancelAllReviewReminders();
    }
  }

  // Test notifications immediately
  static Future<void> showTestReviewNotification() async {

    const androidDetails = AndroidNotificationDetails(
      reviewChannelId,
      'Review Reminders',
      channelDescription: 'Kapal Time review notifications',
      importance: Importance.high,
      priority: Priority.high,
      color: primaryGreen,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _notifications.show(
      id: 999999,
      title: 'How Was Your Haircut?',
      body: 'Your haircut experience matters! Leave a review.',
      notificationDetails: details,
      payload: 'test_appointment',
    );
  }
}
