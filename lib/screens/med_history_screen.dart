import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/med_strings.dart';
import '../l10n/strings.dart';
import '../models/medication.dart';
import '../providers/app_state.dart';
import '../providers/medication_controller.dart';
import '../services/fmt.dart';
import '../services/schedule.dart';

/// Month calendar of medicine doses: taken, skipped, not recorded.
/// Tap a day to see its doses. Colors here are not glucose colors.
class MedHistoryScreen extends StatefulWidget {
  const MedHistoryScreen({super.key});
  @override
  State<MedHistoryScreen> createState() => _MedHistoryScreenState();
}

class _MedHistoryScreenState extends State<MedHistoryScreen> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final n = Medication.dateOnly(DateTime.now());
    _month = DateTime(n.year, n.month);
    _selected = n;
  }

  void _shift(int d) =>
      setState(() => _month = DateTime(_month.year, _month.month + d));

  static const _enMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _arMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final ctrl = context.watch<MedicationController>();
    final t = T(app.settings.arabic);
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final meds = ctrl.medications;
    final logs = ctrl.logs;
    final order = t.dayOrder;
    final first = DateTime(_month.year, _month.month);
    final lead = order.indexOf(first.weekday);
    final count = DateUtils.getDaysInMonth(_month.year, _month.month);
    final rows = ((lead + count) / 7).ceil();
    final months = t.ar ? _arMonths : _enMonths;

    Color? dotFor(DateTime day) {
      final doses = Schedule.dosesOn(meds, day);
      if (doses.isEmpty) return null;
      var tk = 0, sk = 0, ms = 0;
      for (final d in doses) {
        switch (Schedule.stateOf(d, logs, now)) {
          case DoseState.taken:
            tk++;
          case DoseState.skipped:
            sk++;
          case DoseState.missed:
            ms++;
          case DoseState.upcoming:
            break;
        }
      }
      if (tk + sk + ms == 0) return cs.outlineVariant;
      if (ms > 0) return cs.error;
      if (sk > 0) return Colors.amber.shade700;
      return cs.primary;
    }

    final dayDoses = Schedule.dosesOn(meds, _selected);

    return Scaffold(
      appBar: AppBar(title: Text(t.history)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('histPrev'),
                onPressed: () => _shift(-1),
                icon: Icon(
                  t.ar
                      ? Icons.chevron_right_rounded
                      : Icons.chevron_left_rounded,
                ),
              ),
              Expanded(
                child: Text(
                  '${months[_month.month - 1]} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                key: const Key('histNext'),
                onPressed: () => _shift(1),
                icon: Icon(
                  t.ar
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                ),
              ),
            ],
          ),
          Row(
            children: [
              for (final d in order)
                Expanded(
                  child: Center(
                    child: Text(
                      t.dayShort(d),
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (var r = 0; r < rows; r++)
            Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: () {
                      final n = r * 7 + c - lead + 1;
                      if (n < 1 || n > count) return const SizedBox(height: 52);
                      final day = DateTime(_month.year, _month.month, n);
                      final sel = day == _selected;
                      final dot = dotFor(day);
                      return InkWell(
                        key: Key('hday$n'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _selected = day),
                        child: Container(
                          height: 52,
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: sel ? cs.primaryContainer : null,
                            borderRadius: BorderRadius.circular(14),
                            border: day == Medication.dateOnly(now)
                                ? Border.all(color: cs.primary, width: 1.5)
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$n',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: dot ?? Colors.transparent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }(),
                  ),
              ],
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _Legend(cs.primary, t.taken),
              _Legend(Colors.amber.shade700, t.skipped),
              _Legend(cs.error, t.missed),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            fmtLongDate(_selected, t.ar),
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (dayDoses.isEmpty)
            Text(t.ar ? 'مفيش أدوية في اليوم ده' : 'Nothing scheduled this day')
          else
            for (final d in dayDoses)
              _DoseRow(d: d, state: Schedule.stateOf(d, logs, now), t: t),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color c;
  final String label;
  const _Legend(this.c, this.label);
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}

class _DoseRow extends StatelessWidget {
  final ScheduledDose d;
  final DoseState state;
  final T t;
  const _DoseRow({required this.d, required this.state, required this.t});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (label, icon, color) = switch (state) {
      DoseState.taken => (t.taken, Icons.check_circle_rounded, cs.primary),
      DoseState.skipped => (
        t.skipped,
        Icons.remove_circle_rounded,
        Colors.amber.shade700,
      ),
      DoseState.missed => (t.missed, Icons.error_rounded, cs.error),
      DoseState.upcoming => (
        t.upcoming,
        Icons.schedule_rounded,
        cs.onSurfaceVariant,
      ),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(d.med.name),
        subtitle: Text(fmtMinute(d.minute, t.ar)),
        trailing: Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
