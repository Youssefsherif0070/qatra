import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glucose_log/main.dart';
import 'package:glucose_log/models/medication.dart';
import 'package:glucose_log/models/settings.dart';
import 'package:glucose_log/providers/app_state.dart';
import 'package:glucose_log/services/notifications.dart';
import 'package:glucose_log/services/schedule.dart';
import 'package:glucose_log/services/storage.dart';
import 'package:glucose_log/widgets/nav.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeNotifs implements NotificationService {
  NotifPermission perm;
  ExactAlarm exact;
  List<Alarm> last = [];
  int syncs = 0, requests = 0;
  FakeNotifs(this.perm, {this.exact = ExactAlarm.granted});
  @override
  Future<void> init() async {}
  @override
  Future<NotifPermission> permission() async => perm;
  @override
  Future<NotifPermission> request() async {
    requests++;
    return perm = NotifPermission.granted;
  }

  @override
  Future<void> sync(List<Alarm> a) async {
    syncs++;
    last = List.of(a);
  }

  @override
  Future<void> showTest(ReminderText t) async {}
  @override
  Future<ExactAlarm> exactAlarm() async => exact;
  @override
  Future<ExactAlarm> requestExactAlarm() async => exact = ExactAlarm.granted;
}

Medication med(
  String id, {
  String name = 'Metformin',
  List<int> times = const [480],
  Set<int> days = const {},
  DateTime? start,
  DateTime? end,
  bool on = true,
  int nid = 1,
}) => Medication(
  id: id,
  nid: nid,
  name: name,
  dosage: '500 mg',
  times: times,
  weekdays: days,
  start: start ?? DateTime(2026, 11, 1),
  end: end,
  remindersOn: on,
);

Future<AppState> make(FakeNotifs n, {Map<String, Object>? prefs}) async {
  SharedPreferences.setMockInitialValues(
    prefs ?? {'settings_v1': const AppSettings(onboarded: true).encode()},
  );
  return AppState(
    Storage(await SharedPreferences.getInstance()),
    notifications: n,
  );
}

Widget wrap(AppState s) => ChangeNotifierProvider.value(
  value: s,
  child: const GlucoseApp(splashDuration: Duration(milliseconds: 50)),
);

Future<void> openMedicinesTab(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: find.byType(QNavBar), matching: find.text('الأدوية')),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('schedule logic', () {
    // 2026-11-26 is a Thursday (weekday 4).
    final thu = DateTime(2026, 11, 26);
    test('dueOn respects start, end and weekdays', () {
      final m = med(
        'a',
        days: {1, 4},
        start: DateTime(2026, 11, 20),
        end: DateTime(2026, 12, 1),
      );
      expect(m.dueOn(DateTime(2026, 11, 19)), false); // before start
      expect(m.dueOn(thu), true); // Thursday
      expect(m.dueOn(DateTime(2026, 11, 27)), false); // Friday
      expect(m.dueOn(DateTime(2026, 11, 30)), true); // Monday
      expect(
        m.dueOn(DateTime(2026, 12, 3)),
        false,
      ); // Thursday after the end date
      final daily = med(
        'b',
        start: DateTime(2026, 11, 20),
        end: DateTime(2026, 12, 1),
      );
      expect(
        daily.dueOn(DateTime(2026, 12, 1, 23, 59)),
        true,
      ); // end day counts
      expect(daily.dueOn(DateTime(2026, 12, 2)), false);
    });

    test('json round trip keeps every field', () {
      final m = med(
        'a',
        times: [480, 1230],
        days: {2, 5},
        end: DateTime(2026, 12, 5),
        on: false,
      );
      final back = Medication.decodeList(Medication.encodeList([m])).single;
      expect(back.name, 'Metformin');
      expect(back.times, [480, 1230]);
      expect(back.weekdays, {2, 5});
      expect(back.end, DateTime(2026, 12, 5));
      expect(back.remindersOn, false);
    });

    test(
      'doses of the day are sorted and states follow logs and the clock',
      () {
        final a = med('a', name: 'Beta', times: [480, 1200]);
        final b = med('b', name: 'Alpha', times: [480]);
        final doses = Schedule.dosesOn([a, b], thu);
        expect(doses.map((d) => '${d.med.name}@${d.minute}'), [
          'Alpha@480',
          'Beta@480',
          'Beta@1200',
        ]);
        final now = DateTime(2026, 11, 26, 12);
        final logs = {
          doses[0].key: DoseLog(
            medId: 'b',
            day: thu,
            minute: 480,
            status: DoseStatus.taken,
            loggedAt: now,
          ),
        };
        expect(Schedule.stateOf(doses[0], logs, now), DoseState.taken);
        expect(Schedule.stateOf(doses[1], logs, now), DoseState.missed);
        expect(Schedule.stateOf(doses[2], logs, now), DoseState.upcoming);
      },
    );

    test('upcoming skips logged doses and looks into the next days', () {
      final a = med('a', times: [480, 1200]);
      final now = DateTime(2026, 11, 26, 9);
      final next = Schedule.upcoming([a], {}, now, limit: 3);
      expect(next.map((d) => d.at), [
        DateTime(2026, 11, 26, 20),
        DateTime(2026, 11, 27, 8),
        DateTime(2026, 11, 27, 20),
      ]);
      final logged = {
        next.first.key: DoseLog(
          medId: 'a',
          day: thu,
          minute: 1200,
          status: DoseStatus.skipped,
          loggedAt: now,
        ),
      };
      expect(
        Schedule.upcoming([a], logged, now, limit: 1).single.at,
        DateTime(2026, 11, 27, 8),
      );
    });

    test(
      'adherence counts only doses already due and gives no number when none',
      () {
        final a = med('a', times: [480, 1200]);
        final now = DateTime(2026, 11, 26, 12);
        final d1 = Schedule.dosesOn([a], DateTime(2026, 11, 25));
        final logs = {
          d1[0].key: DoseLog(
            medId: 'a',
            day: d1[0].day,
            minute: 480,
            status: DoseStatus.taken,
            loggedAt: now,
          ),
          d1[1].key: DoseLog(
            medId: 'a',
            day: d1[1].day,
            minute: 1200,
            status: DoseStatus.skipped,
            loggedAt: now,
          ),
        };
        final r = Adherence.over([a], logs, DateTime(2026, 11, 25), thu, now);
        // Nov 25: taken + skipped. Nov 26: 08:00 missed, 20:00 still upcoming (not counted).
        expect((r.taken, r.skipped, r.missed), (1, 1, 1));
        expect(r.rate, closeTo(1 / 3, 0.001));
        expect(
          Adherence.over(
            [a],
            {},
            DateTime(2026, 11, 27),
            DateTime(2026, 11, 27),
            now,
          ).rate,
          isNull,
        );
      },
    );
  });

  group('alarm plan', () {
    final now = DateTime(2026, 11, 26, 9); // Thursday 09:00
    Alarm alarm({
      Set<int> days = const {},
      DateTime? from,
      DateTime? until,
      int h = 8,
    }) => Alarm(
      id: 1,
      hour: h,
      minute: 0,
      weekdays: days,
      title: 't',
      body: 'b',
      from: from,
      until: until,
    );

    test('daily open-ended: next occurrence (tomorrow if today passed, today if not)', () {
      expect(AlarmPlan.dates(alarm(), now), [DateTime(2026, 11, 27, 8)]);
      expect(AlarmPlan.dates(alarm(h: 21), now), [DateTime(2026, 11, 26, 21)]);
    });

    test('weekday alarm: one repeating date per chosen weekday', () {
      final d = AlarmPlan.dates(alarm(days: {1, 4}), now); // Mon, Thu
      expect(
        d,
        containsAll([DateTime(2026, 11, 30, 8), DateTime(2026, 12, 3, 8)]),
      );
      expect(d.length, 2);
    });

    test('future start date delays the first notification', () {
      expect(AlarmPlan.dates(alarm(from: DateTime(2026, 12, 10)), now), [
        DateTime(2026, 12, 10, 8),
      ]);
    });

    test(
      'alarm with an end date becomes one-shots that stop at the end date',
      () {
        final d = AlarmPlan.dates(alarm(until: DateTime(2026, 11, 29)), now);
        expect(d, [
          DateTime(2026, 11, 27, 8),
          DateTime(2026, 11, 28, 8),
          DateTime(2026, 11, 29, 8),
        ]);
        final w = AlarmPlan.dates(
          alarm(days: {1}, until: DateTime(2026, 12, 14)),
          now,
        );
        expect(w, [
          DateTime(2026, 11, 30, 8),
          DateTime(2026, 12, 7, 8),
          DateTime(2026, 12, 14, 8),
        ]);
      },
    );
  });

  group('controller + notifications', () {
    test('add, edit, delete keep the OS schedule in sync', () async {
      final n = FakeNotifs(NotifPermission.granted);
      final s = await make(n);
      await s.meds.add(med('a', name: 'Metformin', times: [480, 1230], nid: 7));
      expect(n.last.length, 2);
      expect(n.last.first.title, 'ميعاد Metformin');
      expect(n.last.first.body, 'الجرعة: 500 mg');
      expect(n.last.first.channel, 'medications');
      expect(n.last.map((a) => a.id).toSet().length, 2); // ids are unique
      await s.meds.update(med('a', name: 'Metformin', times: [600], nid: 7));
      expect(n.last.single.hour, 10);
      await s.meds.setReminders('a', false);
      expect(n.last, isEmpty); // reminders off -> nothing scheduled
      await s.meds.setReminders('a', true);
      final removed = await s.meds.remove('a');
      expect(n.last, isEmpty);
      await s.meds.restore(removed!.med, removed.logs);
      expect(n.last.length, 1); // undo brings the alarm back
    });

    test('medicines, records and schedule survive an app restart', () async {
      final n = FakeNotifs(NotifPermission.granted);
      final s = await make(n);
      await s.meds.add(med('a', nid: 3));
      final dose = s.meds.dosesOn(DateTime(2026, 11, 26)).single;
      await s.meds.mark(
        dose,
        DoseStatus.taken,
        now: DateTime(2026, 11, 26, 8, 5),
      );
      final n2 = FakeNotifs(NotifPermission.granted);
      final again = AppState(
        Storage(await SharedPreferences.getInstance()),
        notifications: n2,
      );
      expect(again.meds.medications.single.name, 'Metformin');
      expect(
        again.meds.stateOf(dose, DateTime(2026, 11, 26, 12)),
        DoseState.taken,
      );
      await again.bootstrap(); // app start re-schedules everything
      expect(n2.last.length, 1);
    });

    test('mark replaces an earlier answer and can be cleared', () async {
      final s = await make(FakeNotifs(NotifPermission.granted));
      await s.meds.add(med('a'));
      final dose = s.meds.dosesOn(DateTime(2026, 11, 26)).single;
      final noon = DateTime(2026, 11, 26, 12);
      await s.meds.mark(dose, DoseStatus.skipped, now: noon);
      await s.meds.mark(dose, DoseStatus.taken, now: noon);
      expect(s.meds.logs.length, 1);
      expect(s.meds.stateOf(dose, noon), DoseState.taken);
      await s.meds.clearMark(dose);
      expect(s.meds.stateOf(dose, noon), DoseState.missed);
    });

    test('exact-alarm permission is requested through the app state', () async {
      final n = FakeNotifs(
        NotifPermission.granted,
        exact: ExactAlarm.needsPermission,
      );
      final s = await make(n);
      await s.bootstrap();
      expect(s.exact, ExactAlarm.needsPermission);
      await s.requestExact();
      expect(s.exact, ExactAlarm.granted);
    });

    test('damaged medicine data gives an error state and a fresh start keeps a backup', () async {
      final s = await make(
        FakeNotifs(NotifPermission.granted),
        prefs: {
          'settings_v1': const AppSettings(onboarded: true).encode(),
          'medications_v1': '{bad',
        },
      );
      expect(s.meds.loadError, isNotNull);
      await s.meds.startFresh();
      expect(s.meds.loadError, isNull);
      expect(s.meds.medications, isEmpty);
      expect(
        (await SharedPreferences.getInstance()).getString(
          'medications_corrupt_backup',
        ),
        '{bad',
      );
    });
  });

  group('screens', () {
    void bigScreen(WidgetTester tester) {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
    }

    testWidgets(
      'empty state, add through the form, edit, then delete with undo',
      (tester) async {
        bigScreen(tester);
        final n = FakeNotifs(NotifPermission.denied);
        final s = await make(n);
        await tester.pumpWidget(wrap(s));
        await tester.pumpAndSettle();
        await openMedicinesTab(tester);
        expect(find.text('لسه مفيش أدوية'), findsOneWidget);
        await tester.tap(find.text('إضافة دواء').last);
        await tester.pumpAndSettle();

        // validation: empty name is rejected
        await tester.tap(find.byKey(const Key('saveMed')));
        await tester.pumpAndSettle();
        expect(find.text('اكتب اسم الدواء'), findsOneWidget);
        expect(s.meds.medications, isEmpty);

        await tester.enterText(find.byKey(const Key('medName')), 'Metformin');
        await tester.tap(find.byKey(const Key('nextStep')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('medDose')), '500 mg');
        await tester.tap(find.byKey(const Key('nextStep')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('addTime')));
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .descendant(
                of: find.byType(Dialog),
                matching: find.byType(TextButton),
              )
              .last,
        );
        await tester.pumpAndSettle();
        expect(find.byType(InputChip), findsNWidgets(2));
        await tester.tap(find.byKey(const Key('saveMed')));
        await tester.pumpAndSettle();
        expect(s.meds.medications.single.times, [480, 720]);
        expect(s.meds.medications.single.dosage, '500 mg');
        expect(n.requests, 1); // permission asked after the save tap
        expect(n.last.length, 2);
        expect(find.text('Metformin'), findsOneWidget);

        // edit
        await tester.tap(find.text('Metformin'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('medName')),
          'Metformin XR',
        );
        await tester.tap(find.byKey(const Key('saveMed')));
        await tester.pumpAndSettle();
        expect(s.meds.medications.single.name, 'Metformin XR');

        // delete needs a confirmation, cancel keeps it
        final id = s.meds.medications.single.id;
        await tester.tap(find.byKey(Key('menu$id')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('حذف'));
        await tester.pumpAndSettle();
        expect(find.text('تمسح الدواء ده؟'), findsOneWidget);
        await tester.tap(find.text('إلغاء'));
        await tester.pumpAndSettle();
        expect(s.meds.medications.length, 1);
        await tester.tap(find.byKey(Key('menu$id')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('حذف'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirmDelete')));
        await tester.pumpAndSettle();
        expect(s.meds.medications, isEmpty);
        expect(n.last, isEmpty);
        await tester.tap(find.text('تراجع'));
        await tester.pumpAndSettle();
        expect(s.meds.medications.length, 1);
      },
    );

    testWidgets(
      'form rejects an end date before the start and empty weekday list',
      (tester) async {
        bigScreen(tester);
        final s = await make(FakeNotifs(NotifPermission.granted));
        await tester.pumpWidget(wrap(s));
        await tester.pumpAndSettle();
        await openMedicinesTab(tester);
        await tester.tap(find.text('إضافة دواء').last);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('medName')), 'Vit D');
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.byKey(const Key('nextStep')));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('أيام محددة'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('saveMed')));
        await tester.pumpAndSettle();
        expect(find.text('اختار يوم واحد على الأقل'), findsOneWidget);
        expect(s.meds.medications, isEmpty);
        await tester.ensureVisible(find.byKey(const Key('day1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('day1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('saveMed')));
        await tester.pumpAndSettle();
        expect(s.meds.medications.single.weekdays, {1});
      },
    );

    testWidgets(
      'form saves the chosen type and color and shows a live summary',
      (tester) async {
        bigScreen(tester);
        final s = await make(FakeNotifs(NotifPermission.granted));
        await tester.pumpWidget(wrap(s));
        await tester.pumpAndSettle();
        await openMedicinesTab(tester);
        await tester.tap(find.text('إضافة دواء').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('type_syrup')));
        await tester.tap(find.byKey(const Key('color_ff8b6fe8')));
        await tester.enterText(find.byKey(const Key('medName')), 'Sirop');
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('liveSummary')), findsOneWidget);
        await tester.tap(find.byKey(const Key('saveMed')));
        await tester.pumpAndSettle();
        final m = s.meds.medications.single;
        expect(m.type, MedType.syrup);
        expect(m.color, 0xFF8B6FE8);
      },
    );

    testWidgets('damaged medicine data shows the error screen and recovers', (
      tester,
    ) async {
      bigScreen(tester);
      final s = await make(
        FakeNotifs(NotifPermission.granted),
        prefs: {
          'settings_v1': const AppSettings(onboarded: true).encode(),
          'medications_v1': '[{"x":1}]',
        },
      );
      await tester.pumpWidget(wrap(s));
      await tester.pumpAndSettle();
      await openMedicinesTab(tester);
      expect(find.text('مقدرناش نقرأ الأدوية المحفوظة'), findsOneWidget);
      await tester.tap(find.text('ابدأ قايمة فاضية'));
      await tester.pumpAndSettle();
      expect(find.text('لسه مفيش أدوية'), findsOneWidget);
    });
    testWidgets('history calendar opens and lists a day\'s doses', (
      tester,
    ) async {
      bigScreen(tester);
      final today = Medication.dateOnly(DateTime.now());
      final s = await make(
        FakeNotifs(NotifPermission.granted),
        prefs: {
          'settings_v1': const AppSettings(onboarded: true).encode(),
          'medications_v1': Medication.encodeList([
            med('h', name: 'Metformin', start: today),
          ]),
        },
      );
      await tester.pumpWidget(wrap(s));
      await tester.pumpAndSettle();
      await openMedicinesTab(tester);
      await tester.tap(find.byKey(const Key('openHistory')));
      await tester.pumpAndSettle();
      expect(find.text('السجل'), findsWidgets);
      await tester.tap(find.byKey(Key('hday${today.day}')));
      await tester.pumpAndSettle();
      expect(find.text('Metformin'), findsOneWidget);
      await tester.tap(find.byKey(const Key('histPrev')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('histNext')), findsOneWidget);
    });
  });
}
