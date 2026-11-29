import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/app_state.dart';
import '../services/pdf_report.dart';
import '../services/stats.dart';
import 'common.dart';

enum _Preset { week, month, custom }

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  _Preset _preset = _Preset.week;
  DateTime _from = DateTime.now().subtract(const Duration(days: 6));
  DateTime _to = DateTime.now();
  bool _summary = true, _chart = true, _daily = true, _notes = true;

  void _setPreset(_Preset p) {
    final now = DateTime.now();
    setState(() {
      _preset = p;
      if (p == _Preset.week) {
        _from = now.subtract(const Duration(days: 6));
        _to = now;
      } else if (p == _Preset.month) {
        _from = now.subtract(const Duration(days: 29));
        _to = now;
      }
    });
  }

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (r != null) {
      setState(() {
        _preset = _Preset.custom;
        _from = r.start;
        _to = r.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = T(app.settings.arabic);
    final n = filterRange(app.readings, _from, _to).length;
    final fileName =
        'glucose-report_${dateFmt.format(_from)}_${dateFmt.format(_to)}.pdf';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<_Preset>(
          segments: [
            ButtonSegment(value: _Preset.week, label: Text(t.weekly)),
            ButtonSegment(value: _Preset.month, label: Text(t.monthly)),
            ButtonSegment(value: _Preset.custom, label: Text(t.custom)),
          ],
          selected: {_preset},
          onSelectionChanged: (v) =>
              v.first == _Preset.custom ? _pickRange() : _setPreset(v.first),
        ),
        const SizedBox(height: 12),
        ListTile(
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Theme.of(context).dividerColor),
            borderRadius: BorderRadius.circular(8),
          ),
          leading: const Icon(Icons.date_range),
          title: Text('${dateFmt.format(_from)}  ->  ${dateFmt.format(_to)}'),
          subtitle: Text('${t.count}: $n'),
          onTap: _pickRange,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            t.rollingNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        CheckboxListTile(
          value: _summary,
          onChanged: (v) => setState(() => _summary = v!),
          title: Text(t.includeStats),
        ),
        CheckboxListTile(
          value: _chart,
          onChanged: (v) => setState(() => _chart = v!),
          title: Text(t.includeChart),
        ),
        CheckboxListTile(
          value: _daily,
          onChanged: (v) => setState(() => _daily = v!),
          title: Text(t.groupByDay),
        ),
        CheckboxListTile(
          value: _notes,
          onChanged: (v) => setState(() => _notes = v!),
          title: Text(t.includeNotes),
        ),
        const SizedBox(height: 8),
        if (n == 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(t.noDataInRange),
          ),
        FilledButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(title: Text(t.preview)),
                body: PdfPreview(
                  build: (format) async => buildReportPdf(
                    all: app.readings,
                    from: _from,
                    to: _to,
                    settings: app.settings,
                    options: ReportOptions(
                      summary: _summary,
                      chart: _chart,
                      dailyTable: _daily,
                      notes: _notes,
                    ),
                  ),
                  pdfFileName: fileName,
                  canChangePageFormat: false,
                  canChangeOrientation: false,
                  canDebug: false,
                ),
              ),
            ),
          ),
          icon: const Icon(Icons.picture_as_pdf),
          label: Text('${t.preview}  /  ${t.exportPdf}  /  ${t.printPdf}'),
        ),
      ],
    );
  }
}

/// Report screen opened from other screens (it was a bottom tab before).
class ReportPage extends StatelessWidget {
  const ReportPage({super.key});
  @override
  Widget build(BuildContext context) {
    final t = T(context.watch<AppState>().settings.arabic);
    return Scaffold(
      appBar: AppBar(title: Text(t.reports)),
      body: const ReportScreen(),
    );
  }
}
