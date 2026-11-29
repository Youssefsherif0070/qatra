// Acceptance check: data written by the ORIGINAL (pre-redesign) code must load
// unchanged, accept a new reading, survive a restart, and export correctly.
// Fixtures in test/fixtures/pre_redesign are synthetic and were produced by the
// baseline commit's own encoders (no real data).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:glucose_log/models/reading.dart';
import 'package:glucose_log/models/settings.dart';
import 'package:glucose_log/providers/app_state.dart';
import 'package:glucose_log/services/notifications.dart';
import 'package:glucose_log/services/pdf_report.dart';
import 'package:glucose_log/services/stats.dart';
import 'package:glucose_log/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

String fx(String n) => File('test/fixtures/pre_redesign/$n').readAsStringSync();

Future<AppState> boot() async {
  final a = AppState(
    Storage(await SharedPreferences.getInstance()),
    notifications: const NoopNotificationService(),
  );
  await a.bootstrap();
  return a;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final from = DateTime(2026, 11, 10);
  final to = DateTime(2026, 11, 20);
  final now = DateTime(2026, 11, 26, 12);

  for (final lang in ['ar', 'en']) {
    test('pre-redesign data ($lang): load, add, restart, export range', () async {
      final readingsJson = fx('readings_v1.json');
      final settingsJson = fx('settings_$lang.json');
      SharedPreferences.setMockInitialValues({
        'readings_v1': readingsJson,
        'settings_v1': settingsJson,
      });
      final original = Reading.decodeList(readingsJson);

      // 1. loads unchanged under the new code
      var app = await boot();
      expect(app.readings.length, 7);
      for (final o in original) {
        final r = app.readings.firstWhere((x) => x.id == o.id);
        expect(r.mgdl, o.mgdl);
        expect(r.time, o.time);
        expect(r.context, o.context);
        expect(r.note, o.note);
      }
      final s = app.settings;
      final want = AppSettings.fromJson(
        jsonDecode(settingsJson) as Map<String, dynamic>,
      );
      expect(s.unit, want.unit);
      expect(s.arabic, want.arabic);
      expect(s.lowMgdl, 70);
      expect(s.highMgdl, 180);
      expect(s.patientName, want.patientName);
      expect(s.onboarded, true);

      // 2. add a reading
      await app.add(
        Reading(
          id: 'n1',
          mgdl: 120,
          time: DateTime(2026, 11, 18, 9),
          context: MealContext.fasting,
          note: 'added after redesign',
        ),
      );
      expect(app.readings.length, 8);

      // 3. restart (new AppState over the same stored data)
      app = await boot();
      expect(app.readings.length, 8);
      expect(app.readings.map((r) => r.id), contains('n1'));
      for (final o in original) {
        final r = app.readings.firstWhere((x) => x.id == o.id);
        expect(
          (r.mgdl, r.time, r.context, r.note),
          (o.mgdl, o.time, o.context, o.note),
        );
      }

      // 4. range export: boundaries (23:59:59 on 9th out, 00:00:00 on 10th in,
      //    23:59:59 on 20th in, 00:00:00 on 21st out)
      final rows = filterRange(app.readings, from, to);
      expect(rows.map((r) => r.id).toList(), [
        'i1',
        'i2',
        'i3',
        'i4',
        'n1',
        'i5',
      ]);
      expect(rows.map((r) => r.id), isNot(contains('o1')));
      expect(rows.map((r) => r.id), isNot(contains('o2')));

      final bytes = await buildReportPdf(
        all: app.readings,
        from: from,
        to: to,
        settings: app.settings,
        now: now,
      );
      expect(bytes.length, greaterThan(5000));
      File('${Directory.systemTemp.path}/regress_new_$lang.pdf')
          .writeAsBytesSync(bytes);
    });
  }
}
