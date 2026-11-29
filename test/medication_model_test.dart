import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:glucose_log/models/medication.dart';
import 'package:glucose_log/providers/app_state.dart';
import 'package:glucose_log/services/notifications.dart';
import 'package:glucose_log/services/schedule.dart';
import 'package:glucose_log/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final d0 = DateTime(2026, 11, 1);
  Medication base() =>
      Medication(id: 'a', nid: 1, name: 'X', times: const [480], start: d0);

  test('pause removes doses from that day on, past doses stay', () {
    final m = base().pausedFrom(DateTime(2026, 11, 10));
    expect(m.isPaused, true);
    expect(m.dueOn(DateTime(2026, 11, 9)), true);
    expect(m.dueOn(DateTime(2026, 11, 10)), false);
    expect(m.dueOn(DateTime(2026, 12, 1)), false);
    expect(
      Schedule.upcoming([m], const {}, DateTime(2026, 11, 10, 7), limit: 3),
      isEmpty,
    );
  });

  test(
    'resume makes the resume day due again; the paused days stay excluded',
    () {
      final m = base()
          .pausedFrom(DateTime(2026, 11, 10))
          .resumedOn(DateTime(2026, 11, 14));
      expect(m.isPaused, false);
      expect(m.dueOn(DateTime(2026, 11, 12)), false);
      expect(m.dueOn(DateTime(2026, 11, 13)), false);
      expect(m.dueOn(DateTime(2026, 11, 14)), true);
      // past paused days are not counted as missed
      final a = Adherence.over(
        [m],
        const {},
        DateTime(2026, 11, 10),
        DateTime(2026, 11, 13),
        DateTime(2026, 11, 20),
      );
      expect(a.total, 0);
    },
  );

  test('pausing twice is a no-op; resuming a running medicine is a no-op', () {
    final p = base().pausedFrom(d0).pausedFrom(d0);
    expect(p.pauses.length, 1);
    expect(base().resumedOn(d0).pauses, isEmpty);
  });

  test('type, color and pauses survive save and load', () {
    final m = base()
        .copyWith(type: MedType.injection, color: 0xFF4C8DF6)
        .pausedFrom(DateTime(2026, 11, 10));
    final back = Medication.decodeList(Medication.encodeList([m])).single;
    expect(back.type, MedType.injection);
    expect(back.color, 0xFF4C8DF6);
    expect(back.isPaused, true);
    expect(back.pauses.single.from, DateTime(2026, 11, 10));
  });

  test(
    'data saved before type/color/pauses existed still loads with defaults',
    () {
      final old = jsonEncode([
        {
          'id': 'o',
          'nid': 5,
          'name': 'Old',
          'times': [480],
          'start': d0.toIso8601String(),
        },
      ]);
      final m = Medication.decodeList(old).single;
      expect(m.type, MedType.pill);
      expect(m.color, 0xFF1F8A70);
      expect(m.pauses, isEmpty);
      expect(m.isPaused, false);
    },
  );

  test(
    'a paused medicine gets no notification alarms; resuming brings them back',
    () async {
      SharedPreferences.setMockInitialValues({});
      final app = AppState(
        Storage(await SharedPreferences.getInstance()),
        notifications: const NoopNotificationService(),
      );
      await app.meds.add(base());
      int medAlarms() =>
          app.buildAlarms().where((a) => a.id >= 1000000000).length;
      expect(medAlarms(), 1);
      await app.meds.update(base().pausedFrom(DateTime.now()));
      expect(medAlarms(), 0);
      await app.meds.update(base());
      expect(medAlarms(), 1);
    },
  );
}
