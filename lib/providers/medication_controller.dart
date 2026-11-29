import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/medication.dart';
import '../services/schedule.dart';
import '../services/storage.dart';

/// Owns the medicines and the taken / skipped records. UI reads it with Provider;
/// it never touches widgets. [onChanged] lets the app re-schedule notifications.
class MedicationController extends ChangeNotifier {
  final Storage _storage;
  Future<void> Function()? onChanged;
  List<Medication> _meds = [];
  final Map<String, DoseLog> _logs = {};

  /// Set when saved medicine data could not be read (damaged data).
  String? loadError;

  MedicationController(this._storage) {
    _load();
  }

  void _load() {
    try {
      _meds = _storage.loadMedications();
      _logs
        ..clear()
        ..addEntries(_storage.loadDoseLogs().map((l) => MapEntry(l.key, l)));
      loadError = null;
    } catch (e) {
      _meds = [];
      _logs.clear();
      loadError = '$e';
    }
  }

  void retryLoad() {
    _load();
    notifyListeners();
    onChanged?.call();
  }

  Future<void> startFresh() async {
    await _storage.quarantineMedications();
    _load();
    notifyListeners();
    await onChanged?.call();
  }

  /// Sorted by name.
  List<Medication> get medications => List.unmodifiable(
    [..._meds]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
  );
  Map<String, DoseLog> get logs => Map.unmodifiable(_logs);
  Medication? byId(String id) {
    for (final m in _meds) {
      if (m.id == id) return m;
    }
    return null;
  }

  static final _rng = Random();
  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch}${_rng.nextInt(1000)}';
  static int newNid() => _rng.nextInt(999000) + 100;

  Future<void> _saveMeds(List<Medication> next, {List<DoseLog>? logs}) async {
    await _storage.saveMedications(
      next,
    ); // throws on failure: memory is unchanged
    _meds = next;
    if (logs != null) {
      await _storage.saveDoseLogs(logs);
      _logs
        ..clear()
        ..addEntries(logs.map((l) => MapEntry(l.key, l)));
    }
    notifyListeners();
    await onChanged?.call();
  }

  Future<void> add(Medication m) => _saveMeds([..._meds, m]);

  Future<void> update(Medication m) =>
      _saveMeds([for (final x in _meds) x.id == m.id ? m : x]);

  /// Removes the medicine and its records. Returns what was removed so the UI can offer Undo.
  Future<({Medication med, List<DoseLog> logs})?> remove(String id) async {
    final med = byId(id);
    if (med == null) return null;
    final removed = _logs.values.where((l) => l.medId == id).toList();
    await _saveMeds(
      _meds.where((x) => x.id != id).toList(),
      logs: _logs.values.where((l) => l.medId != id).toList(),
    );
    return (med: med, logs: removed);
  }

  Future<void> restore(Medication med, List<DoseLog> logs) =>
      _saveMeds([..._meds, med], logs: [..._logs.values, ...logs]);

  Future<void> setReminders(String id, bool on) async {
    final m = byId(id);
    if (m != null) await update(m.copyWith(remindersOn: on));
  }

  /// Record a dose as taken or skipped (replaces an earlier answer).
  Future<void> mark(ScheduledDose d, DoseStatus s, {DateTime? now}) async {
    final l = DoseLog(
      medId: d.med.id,
      day: d.day,
      minute: d.minute,
      status: s,
      loggedAt: now ?? DateTime.now(),
    );
    final next = {..._logs, l.key: l};
    await _storage.saveDoseLogs(next.values.toList());
    _logs
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  /// Forget the answer for a dose (back to upcoming / missed).
  Future<void> clearMark(ScheduledDose d) async {
    final next = {..._logs}..remove(d.key);
    await _storage.saveDoseLogs(next.values.toList());
    _logs
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  List<ScheduledDose> dosesOn(DateTime day) => Schedule.dosesOn(_meds, day);
  DoseState stateOf(ScheduledDose d, [DateTime? now]) =>
      Schedule.stateOf(d, _logs, now ?? DateTime.now());
  List<ScheduledDose> upcoming({DateTime? now, int limit = 5}) =>
      Schedule.upcoming(_meds, _logs, now ?? DateTime.now(), limit: limit);
  Adherence adherence(DateTime from, DateTime to, [DateTime? now]) =>
      Adherence.over(_meds, _logs, from, to, now ?? DateTime.now());
}
