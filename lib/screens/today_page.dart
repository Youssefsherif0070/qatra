import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/reading.dart';
import '../models/settings.dart';
import '../widgets/app_widgets.dart';
import '../providers/app_state.dart';
import '../services/stats.dart';
import '../theme/theme.dart';
import '../widgets/common.dart';
import 'add_reading_screen.dart';
import 'report_screen.dart';
import '../l10n/med_strings.dart';
import '../l10n/today_strings.dart';
import '../models/medication.dart';
import '../services/fmt.dart';
import '../services/schedule.dart';
import '../widgets/drop.dart';
import '../providers/medication_controller.dart';

/// Home tab: greeting, latest reading, today at a glance, next reminder.
class TodayPage extends StatelessWidget {
  final void Function(int tab, [int? care]) onGoto;
  const TodayPage({super.key, required this.onGoto});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    final t = T(s.arabic);
    final cs = Theme.of(context).colorScheme;
    if (!app.booted) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          Skeleton(height: 28, width: 180),
          SizedBox(height: 16),
          Skeleton(height: 170, radius: 24),
          SizedBox(height: 12),
          Skeleton(height: 90, radius: 22),
        ],
      );
    }
    final meds = context.watch<MedicationController>();
    final q = Theme.of(context).extension<QStatus>()!;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final last = app.readings.isEmpty ? null : app.readings.first;
    final doses = meds.dosesOn(now);
    final states = [for (final d in doses) meds.stateOf(d, now)];
    final nTaken = states.where((x) => x == DoseState.taken).length;
    final nMissed = states.where((x) => x == DoseState.missed).length;
    final nLeft = states.where((x) => x == DoseState.upcoming).length;
    final next = meds.upcoming(now: now, limit: 1);
    final nextDose =
        next.isNotEmpty &&
            Medication.dateOnly(next.first.at) == Medication.dateOnly(now)
        ? next.first
        : null;
    final hasMeds = meds.medications.isNotEmpty;
    final mood = doses.isEmpty
        ? MascotMood.sleepy
        : nMissed > 0
        ? MascotMood.caring
        : (nLeft == 0 ? MascotMood.happy : MascotMood.sleepy);
    final week = <bool?>[
      for (var i = 6; i >= 0; i--)
        () {
          final day = Medication.dateOnly(now).subtract(Duration(days: i));
          final a = meds.adherence(day, day, now);
          return a.total == 0 ? null : a.taken == a.total;
        }(),
    ];
    Color? tone;
    String? toneNote;
    if (last != null) {
      final st = statusOf(last.mgdl, s);
      if (st != null) {
        tone = switch (st) {
          GlucoseStatus.low => q.skipped,
          GlucoseStatus.high => q.missed,
          GlucoseStatus.inRange => q.taken,
        };
        toneNote = switch (st) {
          GlucoseStatus.low => t.belowNote,
          GlucoseStatus.high => t.aboveNote,
          GlucoseStatus.inRange => t.inRangeNote,
        };
      }
    }
    final onHero = Colors.white;
    final heroBody = hasMeds
        ? Row(
            children: [
              DropGauge(
                value: nTaken,
                total: doses.length,
                semantics: t.doseWord(nTaken, doses.length),
                size: 108,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.nextDose,
                      style: TextStyle(
                        color: onHero.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (nextDose == null)
                      Text(
                        doses.isEmpty
                            ? t.noDosesToday
                            : (nMissed > 0 ? t.caringMissed : t.happyAllDone),
                        style: TextStyle(
                          color: onHero,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      )
                    else ...[
                      Text(
                        nextDose.med.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: onHero,
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      if (nextDose.med.dosage.isNotEmpty)
                        Text(
                          '\u2066${nextDose.med.dosage}\u2069',
                          style: TextStyle(
                            color: onHero.withValues(alpha: 0.85),
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        fmtMinute(nextDose.minute, s.arabic),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          color: Brand.mint,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          )
        : Row(
            children: [
              QatraMascot(mood: MascotMood.sleepy, size: 64, color: Brand.mint),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.addMedHint,
                      style: TextStyle(
                        color: onHero,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.addMedHintSub,
                      style: TextStyle(
                        color: onHero.withValues(alpha: 0.85),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

    Widget statusChip(IconData icon, String label, int n, Color c) => Expanded(
      child: Semantics(
        label: '$label $n',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: c.withValues(alpha: dark ? 0.16 : 0.1),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Icon(icon, color: c, size: 20),
              const SizedBox(height: 4),
              Text(
                '$n',
                style: TextStyle(
                  color: c,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
              Text(
                label,
                style: TextStyle(color: cs.onSurface, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );

    final glucoseCard = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          last == null
              ? const QatraMascot(mood: MascotMood.sleepy, size: 60)
              : GlucoseDrop(
                  value: s.unit == GlucoseUnit.mgdl
                      ? s.toDisplay(last.mgdl).round().toString()
                      : s.toDisplay(last.mgdl).toStringAsFixed(1),
                  unit: s.unitLabel,
                  tone: tone,
                  size: 76,
                ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  last == null ? t.noGlucoseYet : t.lastGlucose,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  last == null
                      ? t.noGlucoseSub
                      : '${t.ctx(last.context)} · ${t.agoText(now.difference(last.time))}',
                  style: TextStyle(color: cs.onSurfaceVariant, height: 1.35),
                ),
                if (toneNote != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 10, color: tone),
                      const SizedBox(width: 6),
                      Text(
                        toneNote,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    void logReading() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddReadingScreen()),
    );

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                dark ? const Color(0xFF14352F) : Brand.tint,
                Theme.of(context).scaffoldBackgroundColor,
              ],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.hello(s.patientName),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      fmtLongDate(now, s.arabic),
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                    if (hasMeds) ...[
                      const SizedBox(height: 8),
                      StreakDrops(
                        days: week,
                        fill: cs.primary,
                        empty: cs.outlineVariant,
                        semantics: t.streakWeek,
                      ),
                    ],
                  ],
                ),
              ),
              QatraMascot(mood: mood, size: 44),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Glucose is the main purpose of Qatra, so its card comes first.
              FadeSlideIn(child: glucoseCard),
              const SizedBox(height: 10),
              FadeSlideIn(
                delayMs: 40,
                child: AppButton(
                  key: const Key('logReading'),
                  label: t.logReading,
                  icon: Icons.add_rounded,
                  onPressed: logReading,
                ),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(
                delayMs: 80,
                child: PressCard(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ReportPage()),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Brand.warm.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: Brand.warm,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.pdfTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              t.pdfSub,
                              style: TextStyle(
                                color: cs.onSurfaceVariant,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: cs.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(
                delayMs: 120,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: Brand.gradient,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      heroBody,
                      if (nextDose != null) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: FilledButton.icon(
                                key: const Key('heroTaken'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Brand.tealDeep,
                                  minimumSize: const Size.fromHeight(50),
                                ),
                                onPressed: () =>
                                    meds.mark(nextDose, DoseStatus.taken),
                                icon: const Icon(Icons.check_rounded),
                                label: Text(t.markTaken),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: OutlinedButton(
                                key: const Key('heroSkip'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white54),
                                  minimumSize: const Size.fromHeight(50),
                                ),
                                onPressed: () =>
                                    meds.mark(nextDose, DoseStatus.skipped),
                                child: Text(t.markSkipped),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (hasMeds) ...[
                const SizedBox(height: 12),
                FadeSlideIn(
                  delayMs: 160,
                  child: Row(
                    children: [
                      statusChip(
                        Icons.check_circle_rounded,
                        t.taken,
                        nTaken,
                        q.taken,
                      ),
                      const SizedBox(width: 8),
                      statusChip(
                        Icons.schedule_rounded,
                        t.remaining,
                        nLeft,
                        q.upcoming,
                      ),
                      const SizedBox(width: 8),
                      statusChip(
                        Icons.error_outline_rounded,
                        t.missed,
                        nMissed,
                        q.missed,
                      ),
                    ],
                  ),
                ),
                if (doses.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    t.timeline,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    t.swipeHint,
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < doses.length; i++)
                    _DoseTile(dose: doses[i], state: states[i], now: now),
                ],
              ],
              const SizedBox(height: 20),
              Text(
                t.safetyShort,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One dose in the timeline. Swipe right = taken, left = skip (buttons do the same).
class _DoseTile extends StatelessWidget {
  final ScheduledDose dose;
  final DoseState state;
  final DateTime now;
  const _DoseTile({required this.dose, required this.state, required this.now});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().settings;
    final t = T(s.arabic);
    final cs = Theme.of(context).colorScheme;
    final q = Theme.of(context).extension<QStatus>()!;
    final meds = context.read<MedicationController>();
    final (icon, c, label) = switch (state) {
      DoseState.taken => (Icons.check_circle_rounded, q.taken, t.taken),
      DoseState.skipped => (Icons.skip_next_rounded, q.skipped, t.skipped),
      DoseState.upcoming => (Icons.schedule_rounded, q.upcoming, t.upcoming),
      DoseState.missed => (Icons.error_outline_rounded, q.missed, t.missed),
    };
    final open = state == DoseState.upcoming || state == DoseState.missed;
    final card = Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                fmtMinute(dose.minute, s.arabic),
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 10),
              Icon(icon, size: 16, color: c),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: c,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            dose.med.name,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          if (dose.med.dosage.isNotEmpty)
            Text(
              '\u2066${dose.med.dosage}\u2069',
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
            ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (open) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () => meds.mark(dose, DoseStatus.taken),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(t.markTaken),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  onPressed: () => meds.mark(dose, DoseStatus.skipped),
                  child: Text(t.markSkipped),
                ),
              ] else
                TextButton(
                  onPressed: () => meds.clearMark(dose),
                  child: Text(t.changeAnswer),
                ),
            ],
          ),
        ],
      ),
    );
    Widget bg(Color col, IconData ic, AlignmentGeometry al) => Container(
      alignment: al,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: col,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(ic, color: Colors.white, size: 28),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: !open
          ? card
          : Dismissible(
              key: ValueKey(dose.key),
              background: bg(
                q.taken,
                Icons.check_rounded,
                AlignmentDirectional.centerStart,
              ),
              secondaryBackground: bg(
                q.skipped,
                Icons.skip_next_rounded,
                AlignmentDirectional.centerEnd,
              ),
              confirmDismiss: (dir) async {
                await meds.mark(
                  dose,
                  dir == DismissDirection.startToEnd
                      ? DoseStatus.taken
                      : DoseStatus.skipped,
                );
                return false;
              },
              child: card,
            ),
    );
  }
}
