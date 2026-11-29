import '../models/medication.dart';

/// Where a scheduled dose stands.
enum DoseState { taken, skipped, upcoming, missed }

/// One dose of one medicine at a specific time.
class ScheduledDose {
  final Medication med;
  final DateTime day;
  final int minute;
  const ScheduledDose(this.med, this.day, this.minute);

  DateTime get at =>
      DateTime(day.year, day.month, day.day, minute ~/ 60, minute % 60);
  String get key => DoseLog.keyOf(med.id, day, minute);
}

/// Pure scheduling logic (no Flutter, easy to test).
class Schedule {
  /// Every dose due on [day], sorted by time then name.
  static List<ScheduledDose> dosesOn(List<Medication> meds, DateTime day) {
    final d = Medication.dateOnly(day);
    final out = <ScheduledDose>[
      for (final m in meds)
        if (m.dueOn(d))
          for (final t in m.times) ScheduledDose(m, d, t),
    ];
    out.sort((a, b) {
      final c = a.minute.compareTo(b.minute);
      return c != 0
          ? c
          : a.med.name.toLowerCase().compareTo(b.med.name.toLowerCase());
    });
    return out;
  }

  static DoseState stateOf(
    ScheduledDose d,
    Map<String, DoseLog> logs,
    DateTime now,
  ) {
    final l = logs[d.key];
    if (l != null) {
      return l.status == DoseStatus.taken ? DoseState.taken : DoseState.skipped;
    }
    return d.at.isAfter(now) ? DoseState.upcoming : DoseState.missed;
  }

  /// Next [limit] doses that are not yet logged and are still in the future (looks [days] ahead).
  static List<ScheduledDose> upcoming(
    List<Medication> meds,
    Map<String, DoseLog> logs,
    DateTime now, {
    int limit = 5,
    int days = 14,
  }) {
    final out = <ScheduledDose>[];
    for (var i = 0; i <= days && out.length < limit; i++) {
      final day = Medication.dateOnly(now).add(Duration(days: i));
      for (final d in dosesOn(meds, DateTime(day.year, day.month, day.day))) {
        if (d.at.isAfter(now) && !logs.containsKey(d.key)) out.add(d);
        if (out.length >= limit) break;
      }
    }
    return out;
  }
}

/// Taken / skipped / missed counts over a period.
class Adherence {
  final int taken, skipped, missed;
  const Adherence(this.taken, this.skipped, this.missed);
  int get total => taken + skipped + missed;

  /// null when nothing was due yet (no number is better than a made-up 100%).
  double? get rate => total == 0 ? null : taken / total;

  /// Counts doses from [from] to [to] (dates, inclusive) that are already in the past at [now].
  static Adherence over(
    List<Medication> meds,
    Map<String, DoseLog> logs,
    DateTime from,
    DateTime to,
    DateTime now,
  ) {
    var t = 0, s = 0, m = 0;
    final end = Medication.dateOnly(to);
    for (
      var d = Medication.dateOnly(from);
      !d.isAfter(end);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      for (final dose in Schedule.dosesOn(meds, d)) {
        switch (Schedule.stateOf(dose, logs, now)) {
          case DoseState.taken:
            t++;
          case DoseState.skipped:
            s++;
          case DoseState.missed:
            m++;
          case DoseState.upcoming:
            break;
        }
      }
    }
    return Adherence(t, s, m);
  }
}
