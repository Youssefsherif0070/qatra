import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/strings.dart';
import '../models/reading.dart';
import '../models/settings.dart';
import 'stats.dart';

class ReportOptions {
  final bool summary;
  final bool chart;
  final bool dailyTable;
  final bool notes;
  const ReportOptions({
    this.summary = true,
    this.chart = true,
    this.dailyTable = true,
    this.notes = true,
  });
}

final _dayFmt = DateFormat('yyyy-MM-dd');
final _timeFmt = DateFormat('HH:mm');

const _red = PdfColor.fromInt(0xFFC62828);
const _green = PdfColor.fromInt(0xFF2E7D32);
const _orange = PdfColor.fromInt(0xFFEF6C00);
const _grey = PdfColor.fromInt(0xFF757575);
const _teal = PdfColor.fromInt(0xFF00695C);

/// Builds the PDF for [all] readings between [from] and [to] (inclusive days).
/// [regular]/[bold] are Arabic-capable TTF bytes (Amiri, bundled in assets).
Future<Uint8List> buildReportPdf({
  required List<Reading> all,
  required DateTime from,
  required DateTime to,
  required AppSettings settings,
  ReportOptions options = const ReportOptions(),
  DateTime? now,
  ByteData? regular,
  ByteData? bold,
}) async {
  final t = T(settings.arabic);
  final rtl = settings.arabic;
  regular ??= await rootBundle.load('assets/fonts/Amiri-Regular.ttf');
  bold ??= await rootBundle.load('assets/fonts/Amiri-Bold.ttf');
  final theme = pw.ThemeData.withFont(
    base: pw.Font.ttf(regular),
    bold: pw.Font.ttf(bold),
    fontFallback: [pw.Font.ttf(regular)],
  );
  final dir = rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;

  final rs = filterRange(all, from, to); // ascending
  final st = Stats.of(rs, settings);
  final unit = settings.unitLabel;
  final generated = now ?? DateTime.now();

  String fmt(double mg) => settings.format(mg);
  pw.Widget txt(
    String s, {
    double size = 10,
    bool b = false,
    PdfColor? c,
    pw.TextAlign? align,
  }) => pw.Text(
    s,
    textDirection: dir,
    textAlign: align,
    style: pw.TextStyle(
      fontSize: size,
      fontWeight: b ? pw.FontWeight.bold : null,
      color: c,
    ),
  );

  // ---- summary cards
  pw.Widget card(String label, String value, {PdfColor? c}) => pw.Container(
    width: 118,
    padding: const pw.EdgeInsets.all(8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey400),
      borderRadius: pw.BorderRadius.circular(6),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        txt(label, size: 9, c: _grey),
        pw.SizedBox(height: 2),
        txt(value, size: 14, b: true, c: c),
      ],
    ),
  );

  pw.Widget summary() => pw.Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      card(t.count, '${st.count}'),
      card('${t.average} ($unit)', fmt(st.avg)),
      card('${t.lowest} ($unit)', fmt(st.min)),
      card('${t.highest} ($unit)', fmt(st.max)),
      if (settings.hasTargets) ...[
        card(t.inRangePct, '${st.inRangePct.toStringAsFixed(0)}%', c: _green),
        card(t.low, '${st.low}', c: _red),
        card(t.inRange, '${st.inRange}', c: _green),
        card(t.high, '${st.high}', c: _orange),
      ],
    ],
  );

  // ---- chart
  pw.Widget chart() {
    final startDay = DateTime(from.year, from.month, from.day);
    final totalDays =
        DateTime(to.year, to.month, to.day).difference(startDay).inDays + 1;
    double xOf(DateTime d) => d.difference(startDay).inMinutes / 1440.0;
    final ys = [
      ...rs.map((r) => settings.toDisplay(r.mgdl)),
      if (settings.hasTargets) settings.toDisplay(settings.lowMgdl!),
      if (settings.hasTargets) settings.toDisplay(settings.highMgdl!),
    ];
    var yMin = ys.reduce((a, b) => a < b ? a : b);
    var yMax = ys.reduce((a, b) => a > b ? a : b);
    final pad =
        (yMax - yMin) * 0.1 + (settings.unit == GlucoseUnit.mgdl ? 5 : 0.3);
    yMin = (yMin - pad).clamp(0, double.infinity);
    yMax += pad;
    final yStep = (yMax - yMin) / 4;
    final xStepDays = (totalDays / 6).ceil().clamp(1, 1000);
    final xTicks = [
      for (var d = 0; d < totalDays; d += xStepDays) d.toDouble(),
      totalDays.toDouble(),
    ];
    final yTicks = [for (var i = 0; i <= 4; i++) yMin + yStep * i];

    pw.LineDataSet band(double mg, PdfColor c) => pw.LineDataSet(
      drawPoints: false,
      color: c,
      lineWidth: 0.8,
      data: [
        pw.PointChartValue(0, settings.toDisplay(mg)),
        pw.PointChartValue(totalDays.toDouble(), settings.toDisplay(mg)),
      ],
    );

    return pw.SizedBox(
      height: 190,
      child: pw.Directionality(
        textDirection: pw
            .TextDirection
            .ltr, // chart axes always LTR (time goes left to right)
        child: pw.Chart(
          grid: pw.CartesianGrid(
            xAxis: pw.FixedAxis(
              xTicks,
              format: (v) => v.round() >= totalDays
                  ? ''
                  : _dayFmt
                        .format(startDay.add(Duration(days: v.round())))
                        .substring(5),
              marginStart: 20,
              marginEnd: 20,
            ),
            yAxis: pw.FixedAxis(
              yTicks,
              format: (v) => settings.unit == GlucoseUnit.mgdl
                  ? v.round().toString()
                  : v.toStringAsFixed(1),
            ),
          ),
          datasets: [
            if (settings.hasTargets) band(settings.lowMgdl!, _red),
            if (settings.hasTargets) band(settings.highMgdl!, _orange),
            pw.LineDataSet(
              color: _teal,
              lineWidth: 1.2,
              pointSize: 3,
              isCurved: false,
              drawPoints: true,
              data: [
                for (final r in rs)
                  pw.PointChartValue(xOf(r.time), settings.toDisplay(r.mgdl)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---- daily averages
  pw.Widget dailyTable() {
    final byDay = <String, List<Reading>>{};
    for (final r in rs) {
      byDay.putIfAbsent(_dayFmt.format(r.time), () => []).add(r);
    }
    final rows = byDay.entries.map((e) {
      final s = Stats.of(e.value, settings);
      return [e.key, '${s.count}', fmt(s.avg), fmt(s.min), fmt(s.max)];
    }).toList();
    return pw.TableHelper.fromTextArray(
      headers: [t.date, t.count, t.average, t.lowest, t.highest],
      data: rows,
      cellStyle: const pw.TextStyle(fontSize: 9),
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: _teal),
      cellAlignment: pw.Alignment.center,
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
    );
  }

  // ---- log table
  pw.Widget logTable() {
    final headers = [
      t.date,
      t.time,
      '${t.value} ($unit)',
      t.when,
      if (settings.hasTargets) t.status,
      if (options.notes)
        t.note.replaceAll(' (optional)', '').replaceAll(' (اختياري)', ''),
    ];
    final rows = rs
        .map(
          (r) => [
            _dayFmt.format(r.time),
            _timeFmt.format(r.time),
            fmt(r.mgdl),
            t.ctx(r.context),
            if (settings.hasTargets) t.statusLabel(statusOf(r.mgdl, settings)!),
            if (options.notes) r.note,
          ],
        )
        .toList();
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      cellStyle: const pw.TextStyle(fontSize: 9),
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: _teal),
      cellAlignment: pw.Alignment.center,
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
      cellDecoration: (index, data, rowNum) {
        return const pw.BoxDecoration();
      },
      cellFormat: (i, d) => d.toString(),
    );
  }

  // Label (follows the language direction) + value (always left-to-right so numbers/units stay intact).
  pw.Widget kv(String k, String v) => pw.Row(
    children: [
      txt('$k: '),
      pw.Text(
        v,
        textDirection: pw.TextDirection.ltr,
        style: const pw.TextStyle(fontSize: 10),
      ),
    ],
  );

  pw.Widget h(String s) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
    child: txt(s, size: 13, b: true, c: _teal),
  );

  final doc = pw.Document(title: t.report, author: t.appTitle);
  doc.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: theme,
        textDirection: dir,
      ),
      footer: (ctx) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: txt('${t.disclaimer} ${t.demoNotice}', size: 7, c: _grey),
          ),
          pw.SizedBox(width: 8),
          pw.Text(
            '${ctx.pageNumber}/${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: _grey),
          ),
        ],
      ),
      build: (ctx) => [
        txt(t.report, size: 22, b: true, c: _teal),
        pw.SizedBox(height: 6),
        if (settings.patientName.trim().isNotEmpty)
          txt('${t.patient}: ${settings.patientName.trim()}'),
        kv(t.from, _dayFmt.format(from)),
        kv(t.to, _dayFmt.format(to)),
        if (settings.hasTargets)
          kv(
            t.target,
            '${fmt(settings.lowMgdl!)} - ${fmt(settings.highMgdl!)} $unit',
          )
        else
          txt(t.notConfigured, c: _grey),
        pw.Row(
          children: [
            txt('${t.generated}: ', c: _grey, size: 8),
            pw.Text(
              '${_dayFmt.format(generated)} ${_timeFmt.format(generated)}',
              textDirection: pw.TextDirection.ltr,
              style: const pw.TextStyle(fontSize: 8, color: _grey),
            ),
          ],
        ),
        pw.Divider(color: PdfColors.grey400),
        if (rs.isEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 20),
            child: txt(t.noDataInRange, size: 12),
          )
        else ...[
          if (options.summary) ...[h(t.stats), summary()],
          if (options.chart) ...[h(t.chart), chart()],
          if (options.dailyTable) ...[h(t.daily), dailyTable()],
          h(t.log),
          logTable(),
        ],
      ],
    ),
  );
  return doc.save();
}
