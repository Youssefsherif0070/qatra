import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/app_state.dart';
import '../services/stats.dart';
import '../widgets/common.dart' as w;
import 'common.dart';
import 'report_screen.dart';

/// Summary for a selectable period, plus a simple bar chart of recent readings.
class StatsPage extends StatefulWidget {
  const StatsPage({super.key});
  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    final t = T(s.arabic);
    final from = DateTime.now().subtract(Duration(days: _days - 1));
    final rs = filterRange(app.readings, from, DateTime.now());
    final st = Stats.of(rs, s);

    Widget tile(String label, String value, {Color? c}) => Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: c, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );

    if (app.readings.isEmpty) {
      return w.EmptyState(
        icon: Icons.insights_rounded,
        title: t.noReadingYetTitle,
        body: t.noReadingYetBody,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 7, label: Text(t.days7)),
            ButtonSegment(value: 30, label: Text(t.days30)),
            ButtonSegment(value: 90, label: Text(t.days90)),
          ],
          selected: {_days},
          onSelectionChanged: (v) => setState(() => _days = v.first),
        ),
        const SizedBox(height: 12),
        if (st.count > 0) _Hero(st: st, s: s, t: t),
        if (st.count > 0) const SizedBox(height: 12),
        if (st.count > 0) _DailyBars(rs: rs, days: _days, s: s),
        const SizedBox(height: 12),
        w.FadeSlideIn(
          key: ValueKey('g$_days'),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              tile(t.count, '${st.count}'),
              tile(
                '${t.average} (${s.unitLabel})',
                st.count == 0 ? '-' : s.format(st.avg),
              ),
              tile(
                '${t.lowest} (${s.unitLabel})',
                st.count == 0 ? '-' : s.format(st.min),
              ),
              tile(
                '${t.highest} (${s.unitLabel})',
                st.count == 0 ? '-' : s.format(st.max),
              ),
              if (s.hasTargets) ...[
                tile(
                  t.inRangePct,
                  '${st.inRangePct.toStringAsFixed(0)}%',
                  c: Colors.green.shade700,
                ),
                tile(
                  '${t.low} / ${t.high}',
                  '${st.low} / ${st.high}',
                  c: Colors.orange.shade800,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (s.hasTargets)
          _RangeBar(st: st, t: t)
        else
          Text(t.noTargetsHint, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        Text(t.rollingNote, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const Key('statsPdf'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ReportPage()),
          ),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(t.makeReport),
        ),
        const SizedBox(height: 16),
        Text(t.disclaimer, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _RangeBar extends StatelessWidget {
  final Stats st;
  final T t;
  const _RangeBar({required this.st, required this.t});

  @override
  Widget build(BuildContext context) {
    if (st.count == 0) return const SizedBox.shrink();
    Widget seg(int n, Color c) => n == 0
        ? const SizedBox.shrink()
        : Expanded(
            flex: n,
            child: Container(height: 18, color: c),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Row(
            children: [
              seg(st.low, Colors.red.shade700),
              seg(st.inRange, Colors.green.shade700),
              seg(st.high, Colors.orange.shade800),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${t.low} ${st.low}  ·  ${t.inRange} ${st.inRange}  ·  ${t.high} ${st.high}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  final Stats st;
  final dynamic s;
  final T t;
  const _Hero({required this.st, required this.s, required this.t});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${t.average} (${s.unitLabel})',
                  style: TextStyle(color: cs.onPrimaryContainer),
                ),
                Text(
                  s.format(st.avg),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.onPrimaryContainer,
                  ),
                ),
                Text(
                  '${t.count}: ${st.count}',
                  style: TextStyle(color: cs.onPrimaryContainer),
                ),
              ],
            ),
          ),
          if (s.hasTargets)
            SizedBox(
              width: 84,
              height: 84,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: st.inRangePct / 100,
                      strokeWidth: 9,
                      backgroundColor: cs.surface.withValues(alpha: 0.6),
                      color: Colors.green.shade700,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${st.inRangePct.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                      Text(
                        t.inRange,
                        style: TextStyle(
                          fontSize: 10,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Daily average bars for the latest days of the period. Colors come only
/// from the user's own range in Settings.
class _DailyBars extends StatelessWidget {
  final List<dynamic> rs;
  final int days;
  final dynamic s;
  const _DailyBars({required this.rs, required this.days, required this.s});
  @override
  Widget build(BuildContext context) {
    final byDay = <DateTime, List<double>>{};
    for (final r in rs) {
      final d = DateTime(r.time.year, r.time.month, r.time.day);
      byDay.putIfAbsent(d, () => []).add(r.mgdl as double);
    }
    final keys = byDay.keys.toList()..sort();
    final shown = keys.length > 14 ? keys.sublist(keys.length - 14) : keys;
    if (shown.isEmpty) return const SizedBox.shrink();
    final avgs = [
      for (final k in shown)
        byDay[k]!.reduce((a, b) => a + b) / byDay[k]!.length,
    ];
    final maxV = avgs.reduce((a, b) => a > b ? a : b);
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: SizedBox(
          height: 120,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < shown.length; i++)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        s.format(avgs[i]),
                        style: const TextStyle(fontSize: 9),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        key: Key('bar$i'),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        height: 8 + 70 * (avgs[i] / maxV),
                        decoration: BoxDecoration(
                          color: () {
                            final st = statusOf(avgs[i], s);
                            return st == null ? cs.primary : statusColor(st);
                          }(),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${shown[i].day}',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
