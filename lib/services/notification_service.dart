import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../data/database.dart';

/// Daily study reminder. Works fully offline (local notification, no server).
class NotificationService {
  NotificationService._();
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const _id = 1001;

  static Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
      await _plugin.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      _ready = true;
    } catch (e) {
      debugPrint('Notification init failed: $e');
    }
  }

  /// Asks the user for notification permission (Android 13+). Returns true if allowed.
  static Future<bool> requestPermission() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  static Future<void> scheduleDaily(int hour, int minute) async {
    await init();
    if (!_ready) return;
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      _id,
      'StudyPro',
      'Time to study! Check today’s goal and your revisions.',
      at,
      const NotificationDetails(
        android: AndroidNotificationDetails('daily_reminder', 'Daily reminder',
            channelDescription: 'Daily study reminder', importance: Importance.high, priority: Priority.high),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancel() async {
    await init();
    if (_ready) await _plugin.cancel(_id);
  }

  /// Re-applies the saved setting (call at app start; alarms can be lost after reinstall/restore).
  static Future<void> applySaved(AppDb db) async {
    if (await db.getSetting('remindOn', '0') != '1') return;
    final t = (await db.getSetting('remindTime', '20:00')).split(':');
    await scheduleDaily(int.tryParse(t[0]) ?? 20, int.tryParse(t.length > 1 ? t[1] : '0') ?? 0);
  }
}
