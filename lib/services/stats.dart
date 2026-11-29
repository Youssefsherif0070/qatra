import '../models/reading.dart';
import '../models/settings.dart';

/// Returns null when the user has not set a target range (no judgement is made).
GlucoseStatus? statusOf(double mgdl, AppSettings s) {
  if (!s.hasTargets) return null;
  if (mgdl < s.lowMgdl!) return GlucoseStatus.low;
  if (mgdl > s.highMgdl!) return GlucoseStatus.high;
  return GlucoseStatus.inRange;
}

class Stats {
  final int count;
  final double avg;
  final double min;
  final double max;
  final int low;
  final int inRange;
  final int high;

  const Stats(
    this.count,
    this.avg,
    this.min,
    this.max,
    this.low,
    this.inRange,
    this.high,
  );

  static const empty = Stats(0, 0, 0, 0, 0, 0, 0);

  double get inRangePct => count == 0 ? 0 : inRange * 100 / count;
  bool get hasTargets => low + inRange + high > 0;

  factory Stats.of(List<Reading> r, AppSettings s) {
    if (r.isEmpty) return empty;
    var sum = 0.0, mn = r.first.mgdl, mx = r.first.mgdl;
    var lo = 0, ok = 0, hi = 0;
    for (final x in r) {
      sum += x.mgdl;
      if (x.mgdl < mn) mn = x.mgdl;
      if (x.mgdl > mx) mx = x.mgdl;
      switch (statusOf(x.mgdl, s)) {
        case GlucoseStatus.low:
          lo++;
        case GlucoseStatus.inRange:
          ok++;
        case GlucoseStatus.high:
          hi++;
        case null:
          break;
      }
    }
    return Stats(r.length, sum / r.length, mn, mx, lo, ok, hi);
  }
}

/// Readings with time inside [from, to] inclusive by DAY (to is end of day).
List<Reading> filterRange(List<Reading> all, DateTime from, DateTime to) {
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day, 23, 59, 59, 999);
  final out =
      all.where((r) => !r.time.isBefore(start) && !r.time.isAfter(end)).toList()
        ..sort((a, b) => a.time.compareTo(b.time));
  return out;
}
