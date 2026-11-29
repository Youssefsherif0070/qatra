import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glucose_log/main.dart';
import 'package:glucose_log/providers/app_state.dart';
import 'package:glucose_log/services/pdf_report.dart';
import 'package:glucose_log/models/reading.dart';
import 'package:glucose_log/models/settings.dart';
import 'package:glucose_log/services/storage.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> makeState({
  bool onboarded = true,
  Map<String, Object> extra = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    if (onboarded) 'settings_v1': const AppSettings(onboarded: true).encode(),
    ...extra,
  });
  return AppState(Storage(await SharedPreferences.getInstance()));
}

Widget app(AppState state) => ChangeNotifierProvider.value(
  value: state,
  child: const GlucoseApp(splashDuration: Duration(milliseconds: 50)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('add a reading through the UI, then it persists', (tester) async {
    final state = await makeState();
    await tester.pumpWidget(app(state));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('navAdd')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qaReading')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '130');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(state.readings.length, 1);
    expect(state.readings.first.mgdl, 130);
    // reload from storage
    final again = AppState(Storage(await SharedPreferences.getInstance()));
    expect(again.readings.length, 1);
  });

  testWidgets('invalid value is rejected', (tester) async {
    final state = await makeState();
    await tester.pumpWidget(app(state));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('navAdd')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qaReading')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '5000');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(state.readings, isEmpty);
  });

  for (final ar in [true, false]) {
    test('PDF builds (${ar ? 'ar' : 'en'})', () async {
      final reg = File('assets/fonts/Amiri-Regular.ttf').readAsBytesSync();
      final bold = File('assets/fonts/Amiri-Bold.ttf').readAsBytesSync();
      ByteData bd(List<int> b) => ByteData.sublistView(Uint8List.fromList(b));
      final now = DateTime(2026, 11, 24, 12);
      final all = [
        for (var d = 0; d < 20; d++)
          for (final h in [7, 14, 22])
            Reading(
              id: '$d$h',
              mgdl: 60.0 + ((d * 37 + h * 11) % 160),
              time: DateTime(2026, 11, 24 - d, h, 5),
              context: MealContext.values[(d + h) % 5],
              note: d % 4 == 0 && h == 7
                  ? (ar ? 'ملاحظة: جري ربع ساعة' : 'walked 15 min')
                  : '',
            ),
      ];
      final bytes = await buildReportPdf(
        all: all,
        from: DateTime(2026, 11, 10),
        to: DateTime(2026, 11, 24),
        settings: AppSettings(
          arabic: ar,
          lowMgdl: 70,
          highMgdl: 180,
          patientName: ar ? 'يوسف شريف' : 'Youssef Sherif',
        ),
        now: now,
        regular: bd(reg),
        bold: bd(bold),
      );
      expect(String.fromCharCodes(bytes.sublist(0, 4)), '%PDF');
      File('${Directory.systemTemp.path}/qatra_out_${ar ? 'ar' : 'en'}.pdf')
          .writeAsBytesSync(bytes);
      // no target configured: PDF must still build, without status/range content
      final nt = await buildReportPdf(
        all: all,
        from: DateTime(2026, 11, 10),
        to: DateTime(2026, 11, 24),
        settings: AppSettings(arabic: ar),
        now: now,
        regular: bd(reg),
        bold: bd(bold),
      );
      File(
        '${Directory.systemTemp.path}/qatra_out_notarget_${ar ? 'ar' : 'en'}.pdf',
      ).writeAsBytesSync(nt);
      // 7-day range, targets set (the preview case)
      final w = await buildReportPdf(
        all: all,
        from: DateTime(2026, 11, 18),
        to: DateTime(2026, 11, 24),
        settings: AppSettings(arabic: ar, lowMgdl: 70, highMgdl: 180),
        now: now,
        regular: bd(reg),
        bold: bd(bold),
      );
      File(
        '${Directory.systemTemp.path}/qatra_out_week_${ar ? 'ar' : 'en'}.pdf',
      ).writeAsBytesSync(w);
      // empty range + mmol
      final e = await buildReportPdf(
        all: all,
        from: DateTime(2020),
        to: DateTime(2020, 1, 7),
        settings: AppSettings(arabic: ar, unit: GlucoseUnit.mmol),
        regular: bd(reg),
        bold: bd(bold),
      );
      expect(e.length, greaterThan(500));
    });
  }
}
