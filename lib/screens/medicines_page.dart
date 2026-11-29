import 'package:flutter/material.dart';

import '../widgets/med_visuals.dart';
import '../widgets/drop.dart';
import '../services/schedule.dart';
import '../services/fmt.dart';
import '../l10n/today_strings.dart';

import '../widgets/nav.dart';

import 'package:provider/provider.dart';

import '../l10n/med_strings.dart';
import '../l10n/strings.dart';
import '../models/medication.dart';
import '../providers/app_state.dart';
import '../providers/medication_controller.dart';
import '../services/notifications.dart';
import '../theme/theme.dart';
import '../widgets/common.dart';
import 'med_history_screen.dart';
import 'medication_form.dart';
import 'reminders_screen.dart';

/// Medicines tab. A switch at the top moves between the medicine list and the
/// existing glucose reminders, so nothing that already worked was removed.
class MedicinesPage extends StatelessWidget {
  final int segment;
  final ValueChanged<int> onSegment;
  const MedicinesPage({
    super.key,
    required this.segment,
    required this.onSegment,
  });

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = T(app.settings.arabic);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: UnderlineTabs(
            key: const Key('careSegment'),
            labels: [t.medicines, t.glucoseReminders],
            selected: segment,
            onChanged: onSegment,
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(
              key: ValueKey(segment),
              child: segment == 0
                  ? const MedicineList()
                  : const RemindersScreen(),
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> openMedicineForm(BuildContext context, {Medication? existing}) =>
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => MedicationFormScreen(existing: existing),
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      ),
    );

class MedicineList extends StatelessWidget {
  const MedicineList({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final ctrl = context.watch<MedicationController>();
    final t = T(app.settings.arabic);
    final cs = Theme.of(context).colorScheme;

    if (ctrl.loadError != null) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: t.medLoadErrorTitle,
        body: t.medLoadErrorBody,
        actionLabel: t.retry,
        onAction: ctrl.retryLoad,
        secondaryLabel: t.startEmptyList,
        onSecondary: ctrl.startFresh,
      );
    }
    final meds = ctrl.medications;
    if (meds.isEmpty) {
      return EmptyState(
        icon: Icons.medication_outlined,
        title: t.noMedicines,
        body: t.noMedicinesBody,
        actionLabel: t.addMedicine,
        onAction: () => openMedicineForm(context),
      );
    }
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (app.permission == NotifPermission.denied)
              _InfoBanner(
                icon: Icons.notifications_off_outlined,
                color: Colors.orange.shade800,
                text: t.notifDeniedShort,
                action: t.allowNotifications,
                onAction: app.requestPermission,
              ),
            if (app.permission == NotifPermission.granted &&
                app.exact == ExactAlarm.needsPermission)
              _InfoBanner(
                icon: Icons.alarm_rounded,
                color: cs.primary,
                text: '${t.exactTitle}. ${t.exactBody}',
                action: t.allow,
                onAction: app.requestExact,
              ),
            if (app.permission == NotifPermission.unsupported)
              _InfoBanner(
                icon: Icons.info_outline_rounded,
                color: cs.primary,
                text: t.notifUnsupported,
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('openHistory'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MedHistoryScreen()),
                ),
                icon: const Icon(Icons.calendar_month_rounded),
                label: Text(t.history),
              ),
            ),
            for (var i = 0; i < meds.length; i++)
              FadeSlideIn(
                key: ValueKey('m${meds[i].id}'),
                delayMs: i * 50,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: MedicineCard(med: meds[i], t: t),
                ),
              ),
            const SizedBox(height: 6),
            Text(
              t.medDisclaimer,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: cs.onSurfaceVariant, height: 1.5),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const _InfoBanner({
    required this.icon,
    required this.color,
    required this.text,
    this.action,
    this.onAction,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    ),
  );
}

class MedicineCard extends StatelessWidget {
  final Medication med;
  final T t;
  const MedicineCard({super.key, required this.med, required this.t});

  Future<void> _delete(BuildContext context) async {
    final ctrl = context.read<MedicationController>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const QatraMascot(mood: MascotMood.worried, size: 64),
              const SizedBox(height: 12),
              Text(
                t.deleteMedTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t.deleteMedBody(med.name),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(c).colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('confirmDelete'),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(c).colorScheme.error,
                  foregroundColor: Theme.of(c).colorScheme.onError,
                ),
                onPressed: () => Navigator.pop(c, true),
                child: Text(t.delete),
              ),
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.pop(c, false),
                child: Text(t.cancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true) return;
    try {
      final removed = await ctrl.remove(med.id);
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(t.medDeleted)),
              ],
            ),
            action: removed == null
                ? null
                : SnackBarAction(
                    label: t.undo,
                    onPressed: () => ctrl.restore(removed.med, removed.logs),
                  ),
          ),
        );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.saveFailed)));
    }
  }

  String? _nextText() {
    final now = DateTime.now();
    final n = Schedule.upcoming([med], const {}, now, limit: 1);
    if (n.isEmpty) return null;
    final d = n.first;
    final today = Medication.dateOnly(now);
    final days = Medication.dateOnly(d.at).difference(today).inDays;
    final time = fmtMinute(d.minute, t.ar);
    if (days == 0) return time;
    if (days == 1) return '${t.tomorrow} $time';
    return '${t.dayShort(d.at.weekday)} $time';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ctrl = context.read<MedicationController>();
    final today = Medication.dateOnly(DateTime.now());
    final color = Color(med.color);
    final ink = medInk(context, color);
    final paused = med.isPaused;
    String? status;
    if (today.isBefore(Medication.dateOnly(med.start))) {
      status = t.notTakingYet;
    }
    if (med.end != null && today.isAfter(Medication.dateOnly(med.end!))) {
      status = t.ended;
    }
    final next = paused || status != null ? null : _nextText();
    return Opacity(
      opacity: paused ? 0.62 : 1,
      child: PressCard(
        onTap: () => openMedicineForm(context, existing: med),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(typeIcon(med.type), color: ink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          med.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        if (med.dosage.isNotEmpty)
                          Text(
                            '\u2066${med.dosage}\u2069',
                            style: TextStyle(color: cs.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ),
                  if (paused)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cs.onSurface.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        t.pausedTag,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  PopupMenuButton<String>(
                    key: Key('menu${med.id}'),
                    tooltip: t.medicines,
                    onSelected: (v) {
                      if (v == 'edit') {
                        openMedicineForm(context, existing: med);
                      } else if (v == 'pause') {
                        ctrl.update(
                          paused
                              ? med.resumedOn(DateTime.now())
                              : med.pausedFrom(DateTime.now()),
                        );
                      } else {
                        _delete(context);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'edit', child: Text(t.editMedicine)),
                      PopupMenuItem(
                        key: Key('pause${med.id}'),
                        value: 'pause',
                        child: Text(paused ? t.resume : t.pause),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          t.delete,
                          style: TextStyle(color: cs.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in med.times)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(dayPartIcon(dayPartOf(m)), size: 16, color: ink),
                          const SizedBox(width: 6),
                          Text(
                            fmtMinute(m, t.ar),
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: ink,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                t.frequencyText(med),
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
              ),
              if (status != null)
                Text(
                  status,
                  style: TextStyle(
                    color: Theme.of(context).extension<QStatus>()!.skipped,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: paused
                        ? Text(
                            t.pausedNote,
                            style: TextStyle(
                              color: cs.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          )
                        : Text(
                            next == null ? t.noNext : t.nextAt(next),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: next == null
                                  ? cs.onSurfaceVariant
                                  : cs.onSurface,
                            ),
                          ),
                  ),
                  IconButton(
                    key: Key('sw${med.id}'),
                    tooltip: med.remindersOn
                        ? t.remindersOnTip
                        : t.remindersOffTip,
                    onPressed: paused
                        ? null
                        : () => ctrl.setReminders(med.id, !med.remindersOn),
                    icon: Icon(
                      med.remindersOn && !paused
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_off_outlined,
                      color: med.remindersOn && !paused
                          ? cs.primary
                          : cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
