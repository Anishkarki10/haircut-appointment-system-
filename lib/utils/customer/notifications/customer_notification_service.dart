// Creates, schedules and cancels local customer device notifications.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../../model/appointment.dart';
import '../../../model/customer_notification.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  static final opened = ValueNotifier<String?>(null);

  static const Color primaryGreen = Color(0xFF075B46);

  // Initialize notification system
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
      onDidReceiveNotificationResponse: (response) => opened.value = response.payload,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    final prefs = await SharedPreferences.getInstance();
    for (final id in prefs.getStringList('reviewNotificationIds') ?? []) {
      final value = int.tryParse(id);
      if (value != null) await _notifications.cancel(id: value);
    }
    await prefs.remove('reviewNotificationIds');
    final launch = await _notifications.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      opened.value = launch?.notificationResponse?.payload;
    }
  }

  // Generate a stable notification ID from appointment ID
  static int _generateNotificationId(String appointmentId) {
    const int prime = 31;
    int hash = 0;

    for (final code in appointmentId.codeUnits) {
      hash = (hash * prime + code) & 0x7fffffff;
    }

    return hash == 0 ? 1 : hash;
  }

  // Use a distinct channel and account-specific ID for customer alerts.
  static String payload(String uid, String appointmentId, String noticeId,
      {bool review = false}) => jsonEncode({
    'uid': uid, 'appointmentId': appointmentId, 'noticeId': noticeId, 'review': review,
  });

  static Map<String, dynamic>? readPayload(String? value) {
    if (value == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(value) as Map);
    } catch (_) {
      return null;
    }
  }

  // Reads the customer ID from the notification.
  static int customerId(String uid, String noticeId) =>
      _generateNotificationId('customer:$uid:$noticeId');

  static NotificationDetails details(CustomerNotificationType type) => NotificationDetails(
    android: AndroidNotificationDetails(
      'customer_${type.name}', 'Customer ${type.name}',
      importance: Importance.high, priority: Priority.high, color: primaryGreen,
    ),
    iOS: const DarwinNotificationDetails(),
  );

  // Displays a customer notice on the device.
  static Future<void> showCustomerNotice(String uid, CustomerNotice notice) async {
    await _notifications.show(
      id: customerId(uid, notice.id),
      title: notice.title, body: notice.message,
      notificationDetails: details(notice.type),
      payload: payload(uid, notice.appointmentId, notice.id,
          review: notice.type == CustomerNotificationType.review),
    );
  }

  // Open the app notification page or its appointment channel.
  static const _settings = MethodChannel('kapaltime/reminders');

  static Future<Map<String, bool>> deviceStatus() async =>
      await _settings.invokeMapMethod<String, bool>('status') ?? {};

  static Future<bool> openSettings(String page) async =>
      await _settings.invokeMethod<bool>(page) ?? false;

  // Keep the existing 24-hour ID. A separate ID lets both alerts coexist.
  static Future<void> syncAppointmentReminders(String uid,
      List<CustomerAppointment> bookings, bool enabled, {bool force = false}) async {
    final now = DateTime.now();
    final wanted = <int, ({String id, String title, DateTime time, CustomerAppointment booking})>{};

    void add(CustomerAppointment booking, String id, String title, DateTime time) {
      if (time.isAfter(now)) {
        wanted[customerId(uid, id)] = (id: id, title: title, time: time, booking: booking);
      }
    }

    if (enabled) {
      for (final booking in bookings) {
        if (!hasUpcomingReminder(booking, now)) continue;
        final id = appointmentReminderId(booking);
        add(booking, id, 'Appointment tomorrow', appointmentReminderTime(booking));
        // Same-day bookings still get this alert even when the day-before time passed.
        add(booking, '$id:start', 'Appointment reminder', booking.startTime);
      }
    }

    // Remove outdated times after a cancellation or reschedule, only for this account.
    for (final item in await _notifications.pendingNotificationRequests()) {
      final data = readPayload(item.payload);
      final id = data?['noticeId'];
      if (data?['uid'] != uid || id is! String || !id.contains(':reminder:')) continue;
      if (!wanted.containsKey(item.id)) {
        await _notifications.cancel(id: item.id);
      } else if (!force) {
        wanted.remove(item.id);
      }
    }
    if (wanted.isEmpty) return;

    for (final entry in wanted.entries) {
      final alert = entry.value;
      final scheduled = tz.TZDateTime.from(alert.time, tz.local);
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) continue;

      // Standard reminders work without asking for special alarm access.
      await _notifications.zonedSchedule(
        id: entry.key,
        title: alert.title,
        body: appointmentNotificationText(alert.booking),
        scheduledDate: scheduled,
        notificationDetails: details(CustomerNotificationType.reminder),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload(uid, alert.booking.id, alert.id),
      );
    }
  }

  // Clears notifications belonging to the specified customer.
  static Future<void> clearCustomerNotices(String uid, Iterable<String> ids) async {
    await syncAppointmentReminders(uid, const [], false);
    for (final id in ids) {
      await _notifications.cancel(id: customerId(uid, id));
    }
  }

  // Cancels the selected notice on the device.
  static Future<void> cancelCustomerNotice(String uid, String id) =>
      _notifications.cancel(id: customerId(uid, id));

  // Cancel a reminder left by the previous version of the app.
  static Future<void> cancelReviewReminder(String appointmentId) async {
    final id = _generateNotificationId(appointmentId);
    await _notifications.cancel(id: id);
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList('reviewNotificationIds') ?? [];
    ids.remove(id.toString());
    await prefs.setStringList('reviewNotificationIds', ids);
  }
}