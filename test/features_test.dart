import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glucose_log/main.dart';
import 'package:glucose_log/models/reminder.dart';
import 'package:glucose_log/models/settings.dart';
import 'package:glucose_log/providers/app_state.dart';
import 'package:glucose_log/services/notifications.dart';
import 'package:glucose_log/services/storage.dart';
import 'package:glucose_log/widgets/nav.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeNotifs implements NotificationService {
  NotifPermission perm;
  List<Alarm> last = [];
  ExactAlarm exact = ExactAlarm.granted;
  int syncs = 0, tests = 0, requests = 0;
  FakeNotifs(this.perm);
  @override
  Future<void> init() async {}
  @override
  Future<NotifPermission> permission() async => perm;
  @override
  Future<NotifPermission> request() async {
    requests++;
    perm = NotifPermission.granted;
    return perm;
  }

  @override
  Future<void> sync(List<Alarm> a) async {
    syncs++;
    last = List.of(a);
  }

  @override
  Future<ExactAlarm> exactAlarm() async => exact;
  @override
  Future<ExactAlarm> requestExactAlarm() async => exact = ExactAlarm.granted;
  @override
  Future<void> showTest(ReminderText t) async => tests++;
}

/// Medicines tab, then the "glucose reminders" segment.
Future<void> openGlucoseReminders(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: find.byType(QNavBar), matching: find.text('الأدوية')),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('تذكيرات القياس'));
  await tester.pump();
  await tester.pumpAndSettle();
}

Future<AppState> make(
  FakeNotifs n, {
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  return AppState(
    Storage(await SharedPreferences.getInstance()),
    notifications: n,
  );
}

Widget wrap(AppState s) => ChangeNotifierProvider.value(
  value: s,
  child: const GlucoseApp(splashDuration: Duration(milliseconds: 50)),
);

void main() {
  test('Reminder.nextFire rolls to tomorrow when time has passed', () {
    const r = Reminder(id: 1, hour: 8, minute: 0);
    expect(
      r.nextFire(DateTime(2026, 11, 24, 7, 59)),
      DateTime(2026, 11, 24, 8),
    );
    expect(r.nextFire(DateTime(2026, 11, 24, 8, 0)), DateTime(2026, 11, 25, 8));
    expect(r.nextFire(DateTime(2026, 12, 31, 9)), DateTime(2027, 1, 1, 8));
  });

  test('reminders persist and sync only reflects current list', () async {
    final n = FakeNotifs(NotifPermission.granted);
    final s = await make(n);
    await s.addReminder(
      const Reminder(id: 1, hour: 8, minute: 0, kind: ReminderKind.fasting),
    );
    await s.addReminder(
      const Reminder(id: 2, hour: 22, minute: 0, kind: ReminderKind.bedtime),
    );
    await s.updateReminder(
      const Reminder(id: 1, hour: 8, minute: 0, enabled: false),
    );
    expect(n.last.map((r) => r.id), [
      2,
    ]); // disabled reminders are not scheduled
    await s.removeReminder(2);
    expect(n.last, isEmpty);
    final again = AppState(Storage(await SharedPreferences.getInstance()));
    expect(again.reminders.length, 1);
    expect(again.reminders.single.id, 1);
  });

  test(
    'old settings (no onboarded key) count as onboarded; new install does not',
    () async {
      final n = FakeNotifs(NotifPermission.granted);
      final old = await make(
        n,
        prefs: {'settings_v1': '{"unit":"mgdl","arabic":true}'},
      );
      expect(old.settings.onboarded, true);
      final fresh = await make(n);
      expect(fresh.settings.onboarded, false);
    },
  );

  test(
    'damaged readings give an error state and a fresh start keeps a backup',
    () async {
      final n = FakeNotifs(NotifPermission.granted);
      final s = await make(n, prefs: {'readings_v1': 'not json'});
      expect(s.loadError, isNotNull);
      await s.startFresh();
      expect(s.loadError, isNull);
      final p = await SharedPreferences.getInstance();
      expect(p.getString('readings_corrupt_backup'), 'not json');
    },
  );

  test('notification text is generic (no readings or advice)', () async {
    final s = await make(FakeNotifs(NotifPermission.granted));
    expect(s.reminderText.body, isNot(contains(RegExp(r'\d'))));
  });

  testWidgets(
    'first run: splash -> onboarding -> setup -> reminders saved -> home',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      final n = FakeNotifs(NotifPermission.denied);
      final s = await make(n);
      await tester.pumpWidget(wrap(s));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(
        find.text('قطرة'),
        findsNothing,
      ); // intro page title is not the brand
      // intro: 3 pages
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('التالي'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('يلا نبدأ'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'يوسف');
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('mmol/L'));
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      // invalid range: only one limit
      await tester.enterText(find.byType(TextField).first, '70');
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
      expect(find.text('أدخل الحدين معًا أو اتركهما فارغين'), findsOneWidget);
      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();
      // reminders step: two presets on by default, permission button visible
      expect(find.text('السماح بالإشعارات'), findsOneWidget);
      await tester.tap(find.text('السماح بالإشعارات'));
      await tester.pumpAndSettle();
      expect(n.requests, 1);
      expect(find.text('الإشعارات شغالة'), findsOneWidget);
      await tester.tap(find.text('إنهاء'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('كله جاهز'), findsOneWidget);
      expect(s.settings.onboarded, true);
      expect(s.settings.unit, GlucoseUnit.mmol);
      expect(s.settings.patientName, 'يوسف');
      expect(s.settings.hasTargets, false);
      expect(s.reminders.length, 2);
      expect(n.last.length, 2);
      await tester.tap(find.text('افتح قطرة'));
      await tester.pumpAndSettle();
      expect(find.textContaining('أهلاً يا يوسف'), findsOneWidget);
      // reminders tab shows both
      await openGlucoseReminders(tester);
      expect(find.text('إرسال'), findsNothing);
      expect(find.text('ابعت إشعار تجريبي'), findsOneWidget);
      await tester.tap(find.text('ابعت إشعار تجريبي'));
      await tester.pumpAndSettle();
      expect(n.tests, 1);
    },
  );

  testWidgets('add reminder from empty state through the sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final n = FakeNotifs(NotifPermission.granted);
    final s = await make(
      n,
      prefs: {'settings_v1': const AppSettings(onboarded: true).encode()},
    );
    await tester.pumpWidget(wrap(s));
    await tester.pumpAndSettle();
    await openGlucoseReminders(tester);
    expect(find.text('لسه مفيش تذكيرات'), findsOneWidget);
    await tester.tap(find.text('إضافة تذكير'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بعد الأكل'));
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(s.reminders.single.kind, ReminderKind.afterMeal);
    expect(n.last.single.id, s.reminders.single.id);
  });

  testWidgets('damaged data shows the error screen and recovers', (
    tester,
  ) async {
    final n = FakeNotifs(NotifPermission.granted);
    final s = await make(
      n,
      prefs: {
        'settings_v1': const AppSettings(onboarded: true).encode(),
        'readings_v1': '{bad',
      },
    );
    await tester.pumpWidget(wrap(s));
    await tester.pumpAndSettle();
    expect(find.text('مقدرناش نقرأ السجل المحفوظ'), findsOneWidget);
    await tester.tap(find.text('ابدأ سجل جديد'));
    await tester.pumpAndSettle();
    expect(find.text('اليوم'), findsWidgets);
  });
}
