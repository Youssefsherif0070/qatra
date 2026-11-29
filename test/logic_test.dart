import 'package:flutter_test/flutter_test.dart';
import 'package:glucose_log/models/reading.dart';
import 'package:glucose_log/models/settings.dart';
import 'package:glucose_log/services/stats.dart';

Reading r(double v, DateTime t) => Reading(
  id: '${t.microsecondsSinceEpoch}',
  mgdl: v,
  time: t,
  context: MealContext.other,
);

void main() {
  const s = AppSettings(lowMgdl: 70, highMgdl: 180);

  test('status uses user range', () {
    expect(statusOf(60, s), GlucoseStatus.low);
    expect(statusOf(70, s), GlucoseStatus.inRange);
    expect(statusOf(180, s), GlucoseStatus.inRange);
    expect(statusOf(181, s), GlucoseStatus.high);
  });

  test('no targets configured -> no status, no range stats', () {
    const n = AppSettings();
    expect(statusOf(60, n), isNull);
    final st = Stats.of([
      r(60, DateTime(2026, 1, 1)),
      r(300, DateTime(2026, 1, 1)),
    ], n);
    expect((st.low, st.inRange, st.high, st.hasTargets), (0, 0, 0, false));
    expect(st.avg, 180);
  });

  test('unit conversion round trip', () {
    const m = AppSettings(unit: GlucoseUnit.mmol);
    expect(m.format(180), '10.0');
    expect(m.fromDisplay(m.toDisplay(126)), closeTo(126, 1e-9));
  });

  test('stats', () {
    final d = DateTime(2026, 11, 1, 8);
    final st = Stats.of([r(50, d), r(100, d), r(200, d), r(150, d)], s);
    expect(st.count, 4);
    expect(st.avg, 125);
    expect(st.min, 50);
    expect(st.max, 200);
    expect((st.low, st.inRange, st.high), (1, 2, 1));
    expect(st.inRangePct, 50);
    expect(Stats.of([], s).count, 0);
  });

  test('range filter is inclusive by whole day and sorted', () {
    final all = [
      r(1, DateTime(2026, 11, 10, 23, 59)),
      r(2, DateTime(2026, 11, 9, 0, 0)),
      r(3, DateTime(2026, 11, 8, 23, 59)),
      r(4, DateTime(2026, 11, 11, 0, 1)),
    ];
    final out = filterRange(all, DateTime(2026, 11, 9), DateTime(2026, 11, 10));
    expect(out.map((e) => e.mgdl), [2, 1]);
  });

  test('json round trip', () {
    final x = Reading(
      id: 'a',
      mgdl: 111.5,
      time: DateTime(2026, 1, 2, 3, 4),
      context: MealContext.fasting,
      note: 'ن',
    );
    final y = Reading.decodeList(Reading.encodeList([x])).single;
    expect(
      (y.mgdl, y.time, y.context, y.note),
      (111.5, x.time, MealContext.fasting, 'ن'),
    );
  });
}
