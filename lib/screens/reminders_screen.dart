import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/reminder.dart';
import '../providers/app_state.dart';
import '../services/notifications.dart';
import '../widgets/common.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = T(app.settings.arabic);
    final list = app.reminders;
    final cs = Theme.of(context).colorScheme;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (app.reminderError != null)
              _Banner(
                icon: Icons.error_outline,
                color: cs.error,
                text: t.scheduleError,
                action: t.retry,
                onAction: app.retrySync,
              ),
            _PermissionBanner(app: app, t: t),
            if (list.isEmpty)
              SizedBox(
                height: 380,
                child: EmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: t.noReminders,
                  body: t.noRemindersBody,
                  actionLabel: t.addReminder,
                  onAction: () => showReminderSheet(context),
                ),
              )
            else ...[
              for (var i = 0; i < list.length; i++)
                FadeSlideIn(
                  key: ValueKey('r${list[i].id}'),
                  delayMs: i * 50,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ReminderTile(r: list[i], t: t),
                  ),
                ),
              const SizedBox(height: 8),
              if (app.permission == NotifPermission.granted)
                OutlinedButton.icon(
                  onPressed: () async {
                    final m = ScaffoldMessenger.of(context);
                    await app.sendTest();
                    m.showSnackBar(SnackBar(content: Text(t.testSent)));
                  },
                  icon: const Icon(Icons.send_rounded),
                  label: Text(t.sendTest),
                ),
              const SizedBox(height: 14),
              Text(
                t.reminderNote,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: cs.onSurfaceVariant, height: 1.5),
              ),
            ],
          ],
        ),
        if (app.syncing)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 3),
          ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const _Banner({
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: const TextStyle(height: 1.4)),
                if (action != null)
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 36),
                    ),
                    child: Text(action!),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _PermissionBanner extends StatelessWidget {
  final AppState app;
  final T t;
  const _PermissionBanner({required this.app, required this.t});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    switch (app.permission) {
      case NotifPermission.granted:
        return const SizedBox.shrink();
      case NotifPermission.unsupported:
        return _Banner(
          icon: Icons.info_outline_rounded,
          color: cs.primary,
          text: t.notifUnsupported,
        );
      case NotifPermission.denied:
        return _Banner(
          icon: Icons.notifications_off_outlined,
          color: Colors.orange.shade800,
          text: t.notifDeniedShort,
          action: t.allowNotifications,
          onAction: app.requestPermission,
        );
    }
  }
}

class _ReminderTile extends StatelessWidget {
  final Reminder r;
  final T t;
  const _ReminderTile({required this.r, required this.t});

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final cs = Theme.of(context).colorScheme;
    final time = TimeOfDay(hour: r.hour, minute: r.minute).format(context);
    return Dismissible(
      key: ValueKey('d${r.id}'),
      background: Container(
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(22),
        ),
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsets.all(20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      secondaryBackground: Container(
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(22),
        ),
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.all(20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        final m = ScaffoldMessenger.of(context);
        app.removeReminder(r.id);
        m.clearSnackBars();
        m.showSnackBar(
          SnackBar(
            content: Text(t.reminderDeleted),
            action: SnackBarAction(
              label: t.undo,
              onPressed: () => app.addReminder(r),
            ),
          ),
        );
      },
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => showReminderSheet(context, existing: r),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 10, 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style:
                            (Theme.of(context).textTheme.headlineMedium ??
                                    const TextStyle())
                                .copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: r.enabled
                                      ? cs.onSurface
                                      : cs.onSurface.withValues(alpha: 0.4),
                                ),
                        child: Text(time),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${t.kind(r.kind)}  ·  ${t.everyDay}',
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: r.enabled,
                  onChanged: (v) => app.updateReminder(r.copyWith(enabled: v)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to add or edit a reminder.
Future<void> showReminderSheet(BuildContext context, {Reminder? existing}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ChangeNotifierProvider.value(
      value: context.read<AppState>(),
      child: _ReminderSheet(existing: existing),
    ),
  );
}

class _ReminderSheet extends StatefulWidget {
  final Reminder? existing;
  const _ReminderSheet({this.existing});
  @override
  State<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<_ReminderSheet> {
  late TimeOfDay _time = TimeOfDay(
    hour: widget.existing?.hour ?? 8,
    minute: widget.existing?.minute ?? 0,
  );
  late ReminderKind _kind = widget.existing?.kind ?? ReminderKind.fasting;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    final app = context.read<AppState>();
    final t = T(app.settings.arabic);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final e = widget.existing;
      if (e == null) {
        await app.addReminder(
          Reminder(
            id: AppState.newReminderId(),
            hour: _time.hour,
            minute: _time.minute,
            kind: _kind,
          ),
        );
      } else {
        await app.updateReminder(
          e.copyWith(
            hour: _time.hour,
            minute: _time.minute,
            kind: _kind,
            enabled: true,
          ),
        );
      }
      // Ask for permission right after the first reminder is saved (a user tap).
      if (app.permission == NotifPermission.denied) {
        await app.requestPermission();
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = t.saveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = T(context.watch<AppState>().settings.arabic);
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.existing == null ? t.addReminder : t.editReminder,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () async {
              final p = await showTimePicker(
                context: context,
                initialTime: _time,
              );
              if (p != null) setState(() => _time = p);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text(
                    _time.format(context),
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w600,
                      color: cs.primary,
                    ),
                  ),
                  Text(
                    t.remindAt,
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(t.reminderFor, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in ReminderKind.values)
                ChoiceChip(
                  label: Text(t.kind(k)),
                  selected: _kind == k,
                  onSelected: (_) => setState(() => _kind = k),
                ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: TextStyle(color: cs.error)),
            ),
          const SizedBox(height: 20),
          GradButton(onPressed: _save, loading: _saving, child: Text(t.save)),
        ],
      ),
    );
  }
}
