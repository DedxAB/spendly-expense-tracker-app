import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/features/recurring/domain/entities/recurring_rule_entity.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class LocalNotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const int _dailyReminderId = 9001;
  static const int _budgetAlertId = 9002;
  static const int _recurringIdBase = 81000;
  static const MethodChannel _systemChannel = MethodChannel('spendly/system');

  static int _recurringNotificationId(String ruleId) =>
      _recurringIdBase + (ruleId.hashCode & 0x7fffffff) % 10000;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      await _configureLocalTimeZone();
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: android);
      await _plugin.initialize(settings);
      await requestPermission();
      _initialized = true;
    } catch (_) {
      // Never crash app startup because notifications failed to init.
    }
  }

  Future<bool> canScheduleExactAlarms() async {
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin == null) return true;
      return await androidPlugin.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestExactAlarmPermission() async {
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin == null) return true;
      return await androidPlugin.requestExactAlarmsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    final exact = await canScheduleExactAlarms();
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<bool?> areNotificationsEnabled() async {
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        return await androidPlugin.areNotificationsEnabled();
      }
      final iosPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (iosPlugin != null) {
        final settings = await iosPlugin.checkPermissions();
        return settings?.isEnabled;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<bool?> requestPermission() async {
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        return await androidPlugin.requestNotificationsPermission();
      }
      final iosPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (iosPlugin != null) {
        return await iosPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> showTestNotification() async {
    try {
      if (!_initialized) await initialize();
      if (!_initialized) return false;
      await _plugin.show(
        9003,
        'Spendly notification test',
        'Notifications are working. You will get reminders at your scheduled time.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'test_notification_channel',
            'Test notifications',
            channelDescription: 'Manual notification test',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _configureLocalTimeZone() async {
    // tz.initializeTimeZones() does not set tz.local; default is UTC which
    // makes scheduled notifications fire at the wrong time.
    // Prefer the device's real IANA timezone id (handles DST correctly).
    try {
      final id = await _systemChannel.invokeMethod<String>('getTimezoneId');
      if (id != null && id.isNotEmpty) {
        final location = tz.timeZoneDatabase.locations[id];
        if (location != null) {
          tz.setLocalLocation(location);
          return;
        }
      }
    } catch (_) {
      // Fall through to offset matching below.
    }
    final now = DateTime.now();
    final offset = now.timeZoneOffset;
    try {
      for (final loc in tz.timeZoneDatabase.locations.values) {
        final tzNow = tz.TZDateTime.from(now, loc);
        if (tzNow.timeZoneOffset == offset) {
          tz.setLocalLocation(loc);
          return;
        }
      }
    } catch (_) {
      // Fall back to UTC below.
    }
    tz.setLocalLocation(tz.UTC);
  }

  Future<void> scheduleDailyReminder({int hour = 20, int minute = 0}) async {
    try {
      if (!_initialized) await initialize();
      if (!_initialized) return;
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        _dailyReminderId,
        'Daily spending check-in',
        'Take 20 seconds to log today\'s spending in Spendly.',
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminder_channel',
            'Daily reminders',
            channelDescription: 'Daily app reminder notifications',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: await _scheduleMode(),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Ignore scheduling failures (permission/device restrictions).
    }
  }

  Future<void> cancelDailyReminder() async {
    try {
      await _plugin.cancel(_dailyReminderId);
    } catch (_) {}
  }

  Future<void> showBudgetAlert(double overBy) async {
    try {
      if (!_initialized) await initialize();
      if (!_initialized) return;
      await _plugin.show(
        _budgetAlertId,
        'Budget exceeded',
        'You are over budget by ${Formatters.currency(overBy)} this month.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'budget_alert_channel',
            'Budget alerts',
            channelDescription: 'Budget threshold notifications',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    } catch (_) {
      // Ignore notification failures.
    }
  }

  Future<void> cancelRecurringReminder(String ruleId) async {
    try {
      await _plugin.cancel(_recurringNotificationId(ruleId));
    } catch (_) {}
  }

  Future<void> syncRecurringReminders(List<RecurringRuleEntity> rules) async {
    try {
      if (!_initialized) await initialize();
      if (!_initialized) return;
      final now = tz.TZDateTime.now(tz.local);
      for (final rule in rules) {
        final nid = _recurringNotificationId(rule.id);
        if (rule.isDeleted || !rule.isActive) {
          await _plugin.cancel(nid);
          continue;
        }

        final due = rule.nextDueDate;
        var scheduled = tz.TZDateTime(
          tz.local,
          due.year,
          due.month,
          due.day,
          9,
          0,
        );

        // If 9am on due day has already passed, don't schedule a stale alert.
        if (scheduled.isBefore(now)) {
          await _plugin.cancel(nid);
          continue;
        }

        final title = 'Recurring due: ${rule.title}';
        final body =
            '${Formatters.currency(rule.amount)} is due today. Tap to review your recurring payments.';

        await _plugin.zonedSchedule(
          nid,
          title,
          body,
          scheduled,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'recurring_due_channel',
              'Recurring reminders',
              channelDescription: 'Reminders for upcoming recurring payments',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: await _scheduleMode(),
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (_) {
      // Ignore scheduling failures.
    }
  }
}

final localNotificationServiceProvider = Provider<LocalNotificationService>((
  ref,
) {
  return LocalNotificationService();
});
