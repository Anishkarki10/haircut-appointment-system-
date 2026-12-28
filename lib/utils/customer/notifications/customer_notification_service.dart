
// Creates, schedules and cancels local customer device notifications.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../../model/shared/appointment.dart';
import '../../../model/customer/notifications/customer_notification.dart';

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

  // Keep only the current confirmed appointments scheduled on this device.
  static Future<void> syncAppointmentReminders(String uid,
      List<CustomerAppointment> bookings, bool enabled, {bool force = false}) async {
    final now = DateTime.now();
    final wanted = <int, CustomerAppointment>{
      if (enabled)
        for (final booking in bookings)
          if (hasUpcomingReminder(booking, now))
            customerId(uid, appointmentReminderId(booking)): booking,
    };
    final pending = await _notifications.pendingNotificationRequests();
    for (final item in pending) {
      final data = readPayload(item.payload);
      if (data?['uid'] != uid) continue;
      final id = data?['noticeId'];
      if (id is String && id.contains(':reminder:')) {
        if (!wanted.containsKey(item.id) || force) {
          await _notifications.cancel(id: item.id);
        } else {
          // The same appointment and time are already scheduled.
          wanted.remove(item.id);
        }
      }
    }
    for (final entry in wanted.entries) {
      final booking = entry.value;
      final scheduled = tz.TZDateTime.from(appointmentReminderTime(booking), tz.local);
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) continue;
      Future<void> schedule(AndroidScheduleMode mode) => _notifications.zonedSchedule(
        id: entry.key,
        title: 'Appointment tomorrow',
        body: appointmentNotificationText(booking),
        scheduledDate: scheduled,
        notificationDetails: details(CustomerNotificationType.reminder),
        androidScheduleMode: mode,
        payload: payload(uid, booking.id, appointmentReminderId(booking)),
      );
      try {
        await schedule(AndroidScheduleMode.exactAllowWhileIdle);
      } on PlatformException catch (e) {
        if (e.code != 'exact_alarms_not_permitted') rethrow;
        // Android may delay reminders if precise alarms are not allowed.
        await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
      }
    }
  }

  // Clears notifications belonging to the specified customer.
  static Future<void> clearCustomerNotices(String uid, Iterable<String> ids) async {
    await syncAppointmentReminders(uid, const [], false);
    for (final id in ids) {
      await _notifications.cancel(id: customerId(uid, id));
    }
  }

  // Requests permission to schedule reminders at exact times.
  static Future<bool> requestExactAlarms() async {
    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestExactAlarmsPermission() ?? false;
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