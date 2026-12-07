
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  static const String appointmentChannel = 'appointment_reminders';
  static const String reviewChannel = 'review_reminders';

  static Future<void> initialize() async {
    tz.initializeTimeZones();

    // Kapal Time's initial timezone.
    tz.setLocalLocation(tz.getLocation('Asia/Kathmandu'));

    const androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings();

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(settings: settings);

    await _notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static int _notificationId(String value) {
    return value.codeUnits.fold<int>(
      0,
          (previous, unit) =>
      (previous * 31 + unit) & 0x7fffffff,
    ) % 2000000000;
  }

  static Future<bool> _isEnabled(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key) ?? true;
  }

  // Schedule appointment reminder 2 hours before appointment.
  static Future<void> scheduleAppointmentReminder({
    required String appointmentId,
    required String barberName,
    required DateTime appointmentTime,
  }) async {
    if (!await _isEnabled('appointmentReminders')) return;

    final reminderTime =
    appointmentTime.subtract(const Duration(hours: 2));

    if (!reminderTime.isAfter(DateTime.now())) return;

    final id = _notificationId('appointment_$appointmentId');

    const androidDetails = AndroidNotificationDetails(
      appointmentChannel,
      'Appointment Reminders',
      channelDescription: 'Reminders for upcoming haircut appointments',
      importance: Importance.max,
      priority: Priority.high,
      color: Color(0xFF075B46),
      styleInformation: BigTextStyleInformation(
        'Your haircut appointment is coming up. Get ready for your fresh look!',
      ),
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _notifications.zonedSchedule(
      id: id,
      title: 'Your Appointment is Coming!',
      body: 'You have a haircut appointment with $barberName in 2 hours.',
      scheduledDate: tz.TZDateTime.from(reminderTime, tz.local),
      notificationDetails: notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: appointmentId,
    );
  }

  // Cancel appointment reminder.
  static Future<void> cancelAppointmentReminder(
      String appointmentId,
      ) async {
    final id = _notificationId('appointment_$appointmentId');

    await _notifications.cancel(id: id);
  }

  // Schedule review reminder 1 hour after completion.
  static Future<void> scheduleReviewReminder({
    required String appointmentId,
    required String barberName,
    required DateTime completedAt,
  }) async {
    if (!await _isEnabled('reviewReminders')) return;

    final reminderTime =
    completedAt.add(const Duration(hours: 1));

    if (!reminderTime.isAfter(DateTime.now())) return;

    final id = _notificationId('review_$appointmentId');

    const androidDetails = AndroidNotificationDetails(
      reviewChannel,
      'Review Reminders',
      channelDescription: 'Reminders to review completed appointments',
      importance: Importance.high,
      priority: Priority.high,
      color: Color(0xFF075B46),
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _notifications.zonedSchedule(
      id: id,
      title: 'How Was Your Haircut?',
      body: 'Share your experience with $barberName. Leave a review!',
      scheduledDate: tz.TZDateTime.from(reminderTime, tz.local),
      notificationDetails: notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: appointmentId,
    );
  }

  static Future<void> cancelReviewReminder(
      String appointmentId,
      ) async {
    final id = _notificationId('review_$appointmentId');

    await _notifications.cancel(id: id);
  }

  // Show an instant test notification.
  static Future<void> showTestNotification() async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        appointmentChannel,
        'Appointment Reminders',
        channelDescription: 'Reminders for appointments',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _notifications.show(
      id: 999999,
      title: 'Kapal Time',
      body: 'Your notifications are working successfully!',
      notificationDetails: details,
    );
  }
}
