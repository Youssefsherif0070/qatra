import 'package:flutter/foundation.dart';

import '../l10n/strings.dart';
import '../l10n/med_strings.dart';
import '../models/reading.dart';
import '../models/reminder.dart';
import '../models/settings.dart';
import '../services/notifications.dart';
import '../services/storage.dart';
import 'medication_controller.dart';

class AppState extends ChangeNotifier {
  final Storage _storage;
  final NotificationService notifications;
  List<Reading> _readings = [];
  List<Reminder> _reminders;

  /// Medicines and dose records. Notifications for them are synced from here too.
  late final MedicationController meds;
  ExactAlarm exact = ExactAlarm.unsupported;
  AppSettings _settings;

  /// Set when saved readings could not be read (damaged data).
  String? loadError;
  bool booted = false;
  NotifPermission permission = NotifPermission.unsupported;
  bool syncing = false;

  /// Last scheduling problem, shown on the reminders screen. null = fine.
  String? reminderError;

  AppState(this._storage, {NotificationService? notifications})
    : notifications = notifications ?? const NoopNotificationService(),
      _reminders = _storage.loadReminders(),
      _settings = _storage.loadSettings() {
    meds = MedicationController(_storage)..onChanged = _syncNotifications;
    _loadReadings();
  }

  void _loadReadings() {
    try {
      _readings = _storage.loadReadings()
        ..sort((a, b) => b.time.compareTo(a.time));
      loadError = null;
    } catch (e) {
      _readings = [];
      loadError = '$e';
    }
  }

  /// Retry reading saved data.
  void retryLoad() {
    _loadReadings();
    notifyListeners();
  }

  /// Keep a copy of the damaged data and start with an empty log.
  Future<void> startFresh() async {
    await _storage.quarantineReadings();
    _loadReadings();
    notifyListeners();
  }

  /// Runs once at startup (while the splash animation plays).
  Future<void> bootstrap() async {
    await notifications.init();
    permission = await notifications.permission();
    exact = await notifications.exactAlarm();
    await _syncNotifications();
    booted = true;
    notifyListeners();
  }

  /// Newest first.
  List<Reading> get readings => List.unmodifiable(_readings);
  List<Reminder> get reminders => List.unmodifiable(
    [..._reminders]..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay)),
  );
  AppSettings get settings => _settings;

  /// The next enabled reminder, or null.
  Reminder? nextReminder([DateTime? now]) {
    final n = now ?? DateTime.now();
    final on = _reminders.where((r) => r.enabled).toList();
    if (on.isEmpty) return null;
    on.sort((a, b) => a.nextFire(n).compareTo(b.nextFire(n)));
    return on.first;
  }

  Future<void> add(Reading r) async {
    final next = [..._readings, r]..sort((a, b) => b.time.compareTo(a.time));
    await _storage.saveReadings(
      next,
    ); // throws on failure: nothing changes in memory
    _readings = next;
    notifyListeners();
  }

  Future<void> update(Reading r) async {
    final next = [for (final x in _readings) x.id == r.id ? r : x]
      ..sort((a, b) => b.time.compareTo(a.time));
    await _storage.saveReadings(next);
    _readings = next;
    notifyListeners();
  }

  Future<void> remove(String id) async {
    final next = _readings.where((x) => x.id != id).toList();
    await _storage.saveReadings(next);
    _readings = next;
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _storage.saveReadings([]);
    _readings = [];
    notifyListeners();
  }

  Future<void> setSettings(AppSettings s) async {
    final langChanged = s.arabic != _settings.arabic;
    _settings = s;
    await _storage.saveSettings(s);
    notifyListeners();
    // Notification text follows the app language.
    if (langChanged) await _syncNotifications();
  }

  // ---- reminders ----

  static int newReminderId() =>
      DateTime.now().millisecondsSinceEpoch % 900000000 + 1000;

  Future<void> addReminder(Reminder r) => _saveReminders([..._reminders, r]);

  Future<void> updateReminder(Reminder r) =>
      _saveReminders([for (final x in _reminders) x.id == r.id ? r : x]);

  Future<void> removeReminder(int id) =>
      _saveReminders(_reminders.where((x) => x.id != id).toList());

  Future<void> _saveReminders(List<Reminder> next) async {
    _reminders = next;
    await _storage.saveReminders(next);
    notifyListeners();
    await _syncNotifications();
  }

  Future<NotifPermission> requestPermission() async {
    permission = await notifications.request();
    exact = await notifications.exactAlarm();
    notifyListeners();
    if (permission == NotifPermission.granted) await _syncNotifications();
    return permission;
  }

  Future<void> requestExact() async {
    exact = await notifications.requestExactAlarm();
    notifyListeners();
    await _syncNotifications();
  }

  Future<void> refreshPermission() async {
    permission = await notifications.permission();
    exact = await notifications.exactAlarm();
    notifyListeners();
  }

  ReminderText get reminderText {
    final t = T(_settings.arabic);
    return ReminderText(t.appTitle, t.notifBody);
  }

  /// Everything the OS should show: glucose reminders plus the medicine times.
  List<Alarm> buildAlarms() {
    final t = T(_settings.arabic);
    final rt = reminderText;
    return [
      for (final r in _reminders.where((r) => r.enabled))
        Alarm(
          id: r.id,
          hour: r.hour,
          minute: r.minute,
          title: rt.title,
          body: rt.body,
        ),
      for (final m in meds.medications.where(
        (m) => m.remindersOn && !m.isPaused,
      ))
        for (var i = 0; i < m.times.length; i++)
          Alarm(
            // 100 ids per medicine, 8 per time slot (weekday alarms use id + weekday).
            id: 1000000000 + m.nid * 100 + i * 8,
            hour: m.times[i] ~/ 60,
            minute: m.times[i] % 60,
            weekdays: m.everyDay ? const {} : m.weekdays,
            title: t.medNotifTitle(m.name),
            body: t.medNotifBody(m.dosage),
            from: m.start,
            until: m.end,
            channel: 'medications',
          ),
    ];
  }

  Future<void> _syncNotifications() async {
    syncing = true;
    notifyListeners();
    try {
      await notifications.sync(buildAlarms());
      reminderError = null;
    } catch (e) {
      reminderError = '$e';
    }
    syncing = false;
    notifyListeners();
  }

  Future<void> retrySync() => _syncNotifications();

  Future<void> sendTest() async {
    try {
      await notifications.showTest(reminderText);
      reminderError = null;
    } catch (e) {
      reminderError = '$e';
    }
    notifyListeners();
  }

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();
}
