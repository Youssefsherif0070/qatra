import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

enum NotifPermission { granted, denied, unsupported }

/// What the reminder text says. Kept generic on purpose: it shows on the lock screen,
/// so it has no readings, no health details and no advice.
class ReminderText {
  final String title;
  final String body;
  const ReminderText(this.title, this.body);
}

/// One daily (or weekly) notification the OS should show. Built from reminders and medicines.
class Alarm {
  final int id;
  final int hour;
  final int minute;

  /// 1 = Monday ... 7 = Sunday. Empty = every day.
  final Set<int> weekdays;
  final String title;
  final String body;

  /// First day it may fire (date only). null = from now.
  final DateTime? from;

  /// Last day it may fire (date only, inclusive). null = forever (repeats).
  final DateTime? until;

  /// 'reminders' (glucose) or 'medications'.
  final String channel;
  const Alarm({
    required this.id,
    required this.hour,
    required this.minute,
    this.weekdays = const {},
    required this.title,
    required this.body,
    this.from,
    this.until,
    this.channel = 'reminders',
  });

  bool get everyDay => weekdays.isEmpty || weekdays.length == 7;
}

/// Can the app ask Android for exact alarm times?
enum ExactAlarm { granted, needsPermission, unsupported }

/// First dates a repeating alarm should fire, and one-shot dates for alarms with an end date.
/// Pure function so it can be unit tested without a phone.
class AlarmPlan {
  /// Up to this many days of one-shot notifications are scheduled for alarms that have an end date.
  static const horizonDays = 45;

  /// Dates (with time) this alarm should be scheduled for, starting after [now].
  /// Open-ended alarms return one date per weekday to repeat on (the next occurrence).
  static List<DateTime> dates(Alarm a, DateTime now) {
    final out = <DateTime>[];
    DateTime at(DateTime d) =>
        DateTime(d.year, d.month, d.day, a.hour, a.minute);
    var day = DateTime(now.year, now.month, now.day);
    if (a.from != null && a.from!.isAfter(day)) {
      day = DateTime(a.from!.year, a.from!.month, a.from!.day);
    }
    if (a.until == null) {
      // repeating: next occurrence for every selected weekday (or one for daily)
      final wanted = a.everyDay ? <int>{0} : a.weekdays;
      for (final w in wanted) {
        var d = day;
        for (var i = 0; i < 8; i++) {
          if ((w == 0 || d.weekday == w) && at(d).isAfter(now)) {
            out.add(at(d));
            break;
          }
          d = DateTime(d.year, d.month, d.day + 1);
        }
      }
      return out;
    }
    final last = DateTime(a.until!.year, a.until!.month, a.until!.day);
    for (var i = 0; i < horizonDays; i++) {
      final d = DateTime(day.year, day.month, day.day + i);
      if (d.isAfter(last)) break;
      if (!a.everyDay && !a.weekdays.contains(d.weekday)) continue;
      if (at(d).isAfter(now)) out.add(at(d));
    }
    return out;
  }
}

abstract class NotificationService {
  /// Prepare the plugin. Never throws; failures show up as [NotifPermission.unsupported].
  Future<void> init();
  Future<NotifPermission> permission();

  /// Must be called from a user tap (Android 13+ shows a system dialog).
  Future<NotifPermission> request();

  /// Make the OS schedule match [alarms] exactly (cancels the rest).
  Future<void> sync(List<Alarm> alarms);
  Future<void> showTest(ReminderText text);

  /// Android 12+ can block exact alarms until the user allows them.
  Future<ExactAlarm> exactAlarm();
  Future<ExactAlarm> requestExactAlarm();
}

/// Used on web / desktop / tests: no OS notifications are possible.
class NoopNotificationService implements NotificationService {
  const NoopNotificationService();
  @override
  Future<void> init() async {}
  @override
  Future<NotifPermission> permission() async => NotifPermission.unsupported;
  @override
  Future<NotifPermission> request() async => NotifPermission.unsupported;
  @override
  Future<void> sync(List<Alarm> alarms) async {}
  @override
  Future<void> showTest(ReminderText text) async {}
  @override
  Future<ExactAlarm> exactAlarm() async => ExactAlarm.unsupported;
  @override
  Future<ExactAlarm> requestExactAlarm() async => ExactAlarm.unsupported;
}

/// Real local (on-device) notifications for Android and iOS. No server, no internet.
class LocalNotificationService implements NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  static const _channelId = 'reminders';
  static const _testId = 999999;

  static bool get platformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> init() async {
    if (!platformSupported) return;
    try {
      tzdata.initializeTimeZones();
      final name = (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(name));
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notification'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Notification init failed: $e');
      _ready = false;
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<NotifPermission> permission() async {
    if (!_ready) return NotifPermission.unsupported;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final on = await _android?.areNotificationsEnabled();
        return on == true ? NotifPermission.granted : NotifPermission.denied;
      }
      final p = await _ios?.checkPermissions();
      return (p?.isEnabled ?? false)
          ? NotifPermission.granted
          : NotifPermission.denied;
    } catch (_) {
      return NotifPermission.denied;
    }
  }

  @override
  Future<NotifPermission> request() async {
    if (!_ready) return NotifPermission.unsupported;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _android?.requestNotificationsPermission();
      } else {
        await _ios?.requestPermissions(alert: true, badge: false, sound: true);
      }
    } catch (e) {
      debugPrint('Permission request failed: $e');
    }
    return permission();
  }

  NotificationDetails _details(String channel) => NotificationDetails(
    android: channel == 'medications'
        ? const AndroidNotificationDetails(
            'medications',
            'Medicine reminders',
            channelDescription: 'Reminders to take your medicines',
            importance: Importance.high,
            priority: Priority.high,
            visibility: NotificationVisibility.private,
          )
        : const AndroidNotificationDetails(
            _channelId,
            'Glucose reminders',
            channelDescription: 'Daily reminders to record a glucose reading',
            importance: Importance.high,
            priority: Priority.high,
            visibility: NotificationVisibility.private,
          ),
    iOS: const DarwinNotificationDetails(),
  );

  @override
  Future<ExactAlarm> exactAlarm() async {
    if (!_ready || defaultTargetPlatform != TargetPlatform.android) {
      return ExactAlarm.unsupported;
    }
    try {
      final ok = await _android?.canScheduleExactNotifications();
      return ok == true ? ExactAlarm.granted : ExactAlarm.needsPermission;
    } catch (_) {
      return ExactAlarm.unsupported;
    }
  }

  @override
  Future<ExactAlarm> requestExactAlarm() async {
    if (!_ready || defaultTargetPlatform != TargetPlatform.android) {
      return ExactAlarm.unsupported;
    }
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('Exact alarm request failed: $e');
    }
    return exactAlarm();
  }

  @override
  Future<void> sync(List<Alarm> alarms) async {
    if (!_ready) return;
    // Cancel everything first, then schedule: no stale alarms survive an edit or delete.
    await _plugin.cancelAll();
    final now = tz.TZDateTime.now(tz.local);
    final exact = await exactAlarm() == ExactAlarm.granted;
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    var oneShot = 0;
    Future<void> put(
      int id,
      Alarm a,
      DateTime when,
      DateTimeComponents? repeat,
    ) => _plugin.zonedSchedule(
      id: id,
      title: a.title,
      body: a.body,
      scheduledDate: tz.TZDateTime(
        tz.local,
        when.year,
        when.month,
        when.day,
        when.hour,
        when.minute,
      ),
      notificationDetails: _details(a.channel),
      androidScheduleMode: mode,
      matchDateTimeComponents: repeat,
    );
    for (final a in alarms) {
      final dates = AlarmPlan.dates(
        a,
        DateTime(
          now.year,
          now.month,
          now.day,
          now.hour,
          now.minute,
          now.second,
        ),
      );
      if (a.until != null) {
        for (final d in dates) {
          await put(1200000000 + oneShot++, a, d, null);
        }
      } else if (a.everyDay) {
        for (final d in dates) {
          await put(a.id, a, d, DateTimeComponents.time);
        }
      } else {
        for (final d in dates) {
          await put(
            a.id + d.weekday,
            a,
            d,
            DateTimeComponents.dayOfWeekAndTime,
          );
        }
      }
    }
  }

  @override
  Future<void> showTest(ReminderText text) async {
    if (!_ready) return;
    await _plugin.show(
      id: _testId,
      title: text.title,
      body: text.body,
      notificationDetails: _details('reminders'),
    );
  }
}
