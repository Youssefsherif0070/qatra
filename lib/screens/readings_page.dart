import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/reading.dart';
import '../providers/app_state.dart';
import '../services/stats.dart';
import '../widgets/common.dart' as w;
import 'add_reading_screen.dart';
import 'common.dart';
import 'report_screen.dart';

/// List of readings grouped by day, with quick filter chips.
class ReadingsPage extends StatefulWidget {
  const ReadingsPage({super.key});
  @override
  State<ReadingsPage> createState() => _ReadingsPageState();
}

class _ReadingsPageState extends State<ReadingsPage> {
  int _days = 0; // 0 = all

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    final t = T(s.arabic);
    var list = app.readings;
    if (_days > 0) {
      final from = DateTime.now().subtract(Duration(days: _days - 1));
      list = filterRange(list, from, DateTime.now()).reversed.toList();
    }
    final chips = {0: t.all, 7: t.days7, 30: t.days30, 90: t.days90};

    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Material(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              key: const Key('readingsPdfCard'),
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReportPage()),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(
                      Icons.picture_as_pdf_rounded,
                      size: 32,
                      color: cs.onPrimaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.makeReport,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: cs.onPrimaryContainer,
                                ),
                          ),
                          Text(
                            t.makeReportBody,
                            style: TextStyle(color: cs.onPrimaryContainer),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: cs.onPrimaryContainer,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              for (final e in chips.entries)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(e.value),
                    selected: _days == e.key,
                    onSelected: (_) => setState(() => _days = e.key),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? w.EmptyState(
                  icon: Icons.water_drop_outlined,
                  title: t.noReadingYetTitle,
                  body: t.noReadingYetBody,
                  actionLabel: t.addReading,
                  onAction: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddReadingScreen()),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final r = list[i];
                    final newDay =
                        i == 0 ||
                        dateFmt.format(list[i - 1].time) !=
                            dateFmt.format(r.time);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (newDay)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                            child: Text(
                              dateFmt.format(r.time),
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                        _ReadingTile(r: r),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ReadingTile extends StatelessWidget {
  final Reading r;
  const _ReadingTile({required this.r});

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final s = app.settings;
    final t = T(s.arabic);
    final st = statusOf(r.mgdl, s);
    final c = st == null ? Colors.blueGrey : statusColor(st);
    return Dismissible(
      key: ValueKey(r.id),
      background: Container(
        color: Colors.red.shade400,
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsets.all(16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      secondaryBackground: Container(
        color: Colors.red.shade400,
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.all(16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        final m = ScaffoldMessenger.of(context);
        app.remove(r.id);
        m.clearSnackBars();
        m.showSnackBar(
          SnackBar(
            content: Text(t.deleted),
            action: SnackBarAction(label: t.undo, onPressed: () => app.add(r)),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: ListTile(
          leading: CircleAvatar(
            radius: 24,
            backgroundColor: c.withValues(alpha: 0.15),
            child: Text(
              s.format(r.mgdl),
              style: TextStyle(
                color: c,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          title: Text(
            '${s.format(r.mgdl)} ${s.unitLabel}${st == null ? '' : '  ·  ${t.statusLabel(st)}'}',
          ),
          subtitle: Text(
            '${timeFmt.format(r.time)}  ·  ${t.ctx(r.context)}${r.note.isEmpty ? '' : '\n${r.note}'}',
          ),
          isThreeLine: r.note.isNotEmpty,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddReadingScreen(existing: r)),
          ),
        ),
      ),
    );
  }
}
