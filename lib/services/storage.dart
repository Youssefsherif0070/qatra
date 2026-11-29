import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/medication.dart';
import '../models/reading.dart';
import '../models/reminder.dart';
import '../models/settings.dart';
import 'secure_kv.dart';

/// Where the app keeps its data. Nothing is uploaded, ever.
///
/// On Android and iOS the JSON lives in the encrypted store ([SecureKv],
/// sealed with the Android Keystore / iOS Keychain), so a rooted phone or a
/// pulled backup cannot read the readings. If no encrypted store is available
/// (tests, a desktop without a keyring, or a keystore that failed), it falls
/// back to shared_preferences, which is NOT encrypted.
///
/// Call [init] once at startup before anything reads through this object.
class Storage {
  static const _kReadings = 'readings_v1';
  static const _kSettings = 'settings_v1';
  static const _kReminders = 'reminders_v1';
  static const _kMeds = 'medications_v1';
  static const _kDoses = 'doselogs_v1';
  static const _kReadingsBackup = 'readings_corrupt_backup';
  static const _kMedsBackup = 'medications_corrupt_backup';
  static const _kDosesBackup = 'doselogs_corrupt_backup';

  /// Everything that moves into the encrypted store.
  static const keys = [
    _kReadings,
    _kSettings,
    _kReminders,
    _kMeds,
    _kDoses,
    _kReadingsBackup,
    _kMedsBackup,
    _kDosesBackup,
  ];

  final SharedPreferences _p;
  final SecureKv? _kv;

  /// Decrypted values, read once at startup so the rest of the app can stay
  /// synchronous.
  final Map<String, String> _cache = {};

  Storage(this._p, {SecureKv? secure}) : _kv = secure;

  /// True when values are stored encrypted.
  bool get encrypted => _kv != null;

  /// Reads the encrypted values into memory and moves anything an older
  /// version left in shared_preferences into the encrypted store.
  ///
  /// Never throws: a key that cannot be read falls back to its plain copy, so
  /// a damaged keystore cannot lock the user out of their own readings.
  Future<void> init() async {
    final kv = _kv;
    if (kv == null) return;
    for (final key in keys) {
      final legacy = _p.getString(key);
      try {
        final stored = await kv.read(key);
        if (stored != null) {
          _cache[key] = stored;
          // The encrypted copy is authoritative; drop a stale plain one.
          if (legacy != null) await _p.remove(key);
          continue;
        }
        if (legacy == null) continue;
        await kv.write(key, legacy);
        _cache[key] = legacy;
        // Only remove the plain copy once the encrypted one is safely written.
        await _p.remove(key);
      } catch (_) {
        if (legacy != null) _cache[key] = legacy;
      }
    }
  }

  String? _read(String key) => _kv == null ? _p.getString(key) : _cache[key];

  Future<void> _write(String key, String value) async {
    final kv = _kv;
    if (kv == null) {
      await _p.setString(key, value);
      return;
    }
    await kv.write(key, value);
    _cache[key] = value;
  }

  Future<void> _remove(String key) async {
    final kv = _kv;
    if (kv == null) {
      await _p.remove(key);
      return;
    }
    await kv.delete(key);
    _cache.remove(key);
  }

  /// Throws [FormatException]-like errors when stored data is damaged,
  /// so the app can show an error state instead of silently losing data.
  List<Reading> loadReadings() {
    final s = _read(_kReadings);
    if (s == null) return [];
    return Reading.decodeList(s);
  }

  /// Keep the damaged text under another key, then start empty.
  Future<void> quarantineReadings() async {
    final s = _read(_kReadings);
    if (s != null) await _write(_kReadingsBackup, s);
    await _remove(_kReadings);
  }

  Future<void> saveReadings(List<Reading> l) =>
      _write(_kReadings, Reading.encodeList(l));

  AppSettings loadSettings() {
    final s = _read(_kSettings);
    if (s == null) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings s) => _write(_kSettings, s.encode());

  List<Reminder> loadReminders() {
    final s = _read(_kReminders);
    if (s == null) return [];
    try {
      return Reminder.decodeList(s);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveReminders(List<Reminder> l) =>
      _write(_kReminders, Reminder.encodeList(l));

  /// Throws when the stored text is damaged, so the controller can show an error state.
  List<Medication> loadMedications() {
    final s = _read(_kMeds);
    if (s == null) return [];
    return Medication.decodeList(s);
  }

  Future<void> saveMedications(List<Medication> l) =>
      _write(_kMeds, Medication.encodeList(l));

  List<DoseLog> loadDoseLogs() {
    final s = _read(_kDoses);
    if (s == null) return [];
    return DoseLog.decodeList(s);
  }

  Future<void> saveDoseLogs(List<DoseLog> l) =>
      _write(_kDoses, DoseLog.encodeList(l));

  /// Keep the damaged medicine data under another key, then start empty.
  Future<void> quarantineMedications() async {
    final m = _read(_kMeds);
    final d = _read(_kDoses);
    if (m != null) await _write(_kMedsBackup, m);
    if (d != null) await _write(_kDosesBackup, d);
    await _remove(_kMeds);
    await _remove(_kDoses);
  }
}
