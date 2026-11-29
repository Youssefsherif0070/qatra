import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glucose_log/main.dart';
import 'package:glucose_log/models/medication.dart';
import 'package:glucose_log/models/settings.dart';
import 'package:glucose_log/providers/app_state.dart';
import 'package:glucose_log/services/notifications.dart';
import 'package:glucose_log/services/storage.dart';
import 'package:glucose_log/widgets/nav.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> make({bool arabic = true, bool dark = false}) async {
  final today = Medication.dateOnly(DateTime.now());
  SharedPreferences.setMockInitialValues({
    'settings_v1': AppSettings(
      onboarded: true,
      arabic: arabic,
      dark: dark,
      patientName: 'Youssef',
    ).encode(),
    'medications_v1': Medication.encodeList([
      Medication(
        id: 'a',
        nid: 1,
        name: 'Metformin extended release long name',
        dosage: '500 mg',
        times: const [480, 1200],
        start: today,
      ),
      Medication(
        id: 'b',
        nid: 2,
        name: 'Vitamin D',
        times: const [840],
        weekdays: const {1, 4},
        start: today,
        end: today.add(const Duration(days: 30)),
        notes: 'After lunch',
      ),
    ]),
  });
  return AppState(
    Storage(await SharedPreferences.getInstance()),
    notifications: const NoopNotificationService(),
  );
}

Widget host(AppState s, {double scale = 1}) => ChangeNotifierProvider.value(
  value: s,
  child: MediaQuery(
    data: MediaQueryData(
      size: const Size(390, 844),
      textScaler: TextScaler.linear(scale),
    ),
    child: const GlucoseApp(splashDuration: Duration(milliseconds: 30)),
  ),
);

void main() {
  for (final scale in [1.0, 2.0]) {
    for (final ar in [true, false]) {
      // overflow details are printed by Flutter before the test fails
      testWidgets(
        'medicines list and form: no overflow at ${(scale * 100).round()}% text, ${ar ? 'ar' : 'en'}',
        (tester) async {
          tester.view.physicalSize = const Size(390 * 3, 844 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          final s = await make(arabic: ar);
          final oldHandler = FlutterError.onError;
          FlutterError.onError = (d) =>
              debugPrint('OVF ${d.toString().split('\n').take(30).join('\n')}');
          addTearDown(() => FlutterError.onError = oldHandler);
          await tester.pumpWidget(host(s, scale: scale));
          await tester.pumpAndSettle();
          await tester.tap(
            find.descendant(
              of: find.byType(QNavBar),
              matching: find.text(ar ? 'الأدوية' : 'Medicines'),
            ),
          );
          await tester.pumpAndSettle();
          final e1 = tester.takeException();
          if (e1 != null) {
            debugPrint('LISTOVERFLOW $e1');
          }
          expect(e1, isNull);
          await tester.tap(find.byKey(const Key('navAdd')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('qaMedicine')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.enterText(find.byKey(const Key('medName')), 'A');
          for (var i = 0; i < 2; i++) {
            await tester.tap(find.byKey(const Key('nextStep')));
            await tester.pumpAndSettle();
          }
          await tester.tap(find.text(ar ? 'أيام محددة' : 'Specific days'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'medicines list meets tap-target, label and contrast guidelines (light and dark)',
    (tester) async {
      for (final dark in [false, true]) {
        tester.view.physicalSize = const Size(390 * 3, 844 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final handle = tester.ensureSemantics();
        final s = await make(dark: dark);
        await tester.pumpWidget(host(s));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(QNavBar),
            matching: find.text('الأدوية'),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  testWidgets(
    'Today screen and quick-add sheet meet tap-target, label and contrast guidelines',
    (tester) async {
      for (final dark in [false, true]) {
        tester.view.physicalSize = const Size(390 * 3, 844 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final handle = tester.ensureSemantics();
        final s = await make(dark: dark);
        await tester.pumpWidget(host(s));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.tap(find.byKey(const Key('navAdd')));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
        await tester.pumpWidget(const SizedBox());
      }
    },
  );
}
