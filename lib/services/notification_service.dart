import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _staminaNotificationId = 1001;
  static const String _channelId = 'stamina_reminder';
  static const String _channelName = 'Stamina Reminder';
  static const String _channelDesc =
      'Notifies you when your stamina is full';

  /// Must be called once at app startup
  Future<void> initialize() async {
    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(initSettings);
  }

  /// Schedule a notification for when stamina will be full.
  /// [currentStamina] - current stamina amount
  /// [maxStamina] - maximum stamina (e.g. 240)
  /// [regenMinutesPerPoint] - minutes per 1 stamina point (e.g. 6 for HSR)
  Future<void> scheduleStaminaNotification({
    required int currentStamina,
    required int maxStamina,
    required int regenMinutesPerPoint,
  }) async {
    // Cancel any existing stamina notification
    await _plugin.cancel(_staminaNotificationId);

    final missingStamina = maxStamina - currentStamina;
    if (missingStamina <= 0) return;

    final minutesToFull = missingStamina * regenMinutesPerPoint;
    final fillTime =
        DateTime.now().add(Duration(minutes: minutesToFull));

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    final details = NotificationDetails(android: androidDetails);
    final tzFillTime = tz.TZDateTime.from(fillTime, tz.local);

    await _plugin.zonedSchedule(
      _staminaNotificationId,
      '⚡ Stamina Full!',
      'Your stamina is now at $maxStamina/$maxStamina. Time to play!',
      tzFillTime,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Cancel the stamina reminder notification
  Future<void> cancelStaminaNotification() async {
    await _plugin.cancel(_staminaNotificationId);
  }

  /// Cancel all notifications
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  /// Show an immediate test notification
  Future<void> showTestNotification() async {
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    await _plugin.show(
      9999,
      '🎮 Pity Tracker',
      'Notifications are working!',
      NotificationDetails(android: androidDetails),
    );
  }
}
