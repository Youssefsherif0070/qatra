import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/reminder.dart';
import '../models/settings.dart';
import '../providers/app_state.dart';
import '../services/notifications.dart';
import '../theme/theme.dart';
import '../widgets/common.dart';

/// First-run flow: 3 intro pages, then a 4-step profile setup, then a "ready" page.
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _setup = false;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 380),
    child: _setup
        ? _ProfileSetup(key: const ValueKey('setup'), onDone: widget.onDone)
        : _Intro(
            key: const ValueKey('intro'),
            onFinish: () => setState(() => _setup = true),
          ),
  );
}

// ---------------- intro ----------------

class _Intro extends StatefulWidget {
  final VoidCallback onFinish;
  const _Intro({super.key, required this.onFinish});
  @override
  State<_Intro> createState() => _IntroState();
}

class _IntroState extends State<_Intro> {
  final _pc = PageController();
  int _i = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _next() {
    if (_i == 2) {
      widget.onFinish();
    } else {
      _pc.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    final t = T(s.arabic);
    final pages = [
      (Icons.edit_note_rounded, t.ob1Title, t.ob1Body),
      (Icons.notifications_active_rounded, t.ob2Title, t.ob2Body),
      (Icons.picture_as_pdf_rounded, t.ob3Title, t.ob3Body),
    ];
    return Scaffold(
      body: BrandBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () =>
                          app.setSettings(s.copyWith(arabic: !s.arabic)),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.language, size: 18),
                          const SizedBox(width: 6),
                          Text(s.arabic ? 'English' : 'العربية'),
                        ],
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: widget.onFinish,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      child: Text(t.skip),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pc,
                  itemCount: pages.length,
                  onPageChanged: (i) => setState(() => _i = i),
                  itemBuilder: (_, i) {
                    final p = pages[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FadeSlideIn(
                            key: ValueKey('ill$i${s.arabic}'),
                            child: _Illustration(icon: p.$1),
                          ),
                          const SizedBox(height: 36),
                          FadeSlideIn(
                            key: ValueKey('txt$i${s.arabic}'),
                            delayMs: 120,
                            child: Column(
                              children: [
                                Text(
                                  p.$2,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w600,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  p.$3,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 16.5,
                                    height: 1.55,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(
                  t.safetyShort,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 12.5,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Row(
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < 3; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsetsDirectional.only(end: 6),
                            width: _i == i ? 26 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(
                                alpha: _i == i ? 1 : 0.4,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 170,
                      child: FilledButton(
                        onPressed: _next,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Brand.teal,
                        ),
                        child: Text(_i == 2 ? t.getStarted : t.next),
                      ),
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

class _Illustration extends StatelessWidget {
  final IconData icon;
  const _Illustration({required this.icon});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 240,
    height: 240,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 240,
          height: 240,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.10),
          ),
        ),
        Container(
          width: 180,
          height: 180,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.16),
          ),
        ),
        Container(
          width: 122,
          height: 122,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(36),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Icon(icon, size: 64, color: Brand.teal),
        ),
        const Positioned(top: 18, right: 34, child: _Dot(14)),
        const Positioned(bottom: 30, left: 26, child: _Dot(10)),
        const Positioned(top: 60, left: 12, child: _Dot(8)),
      ],
    ),
  );
}

class _Dot extends StatelessWidget {
  final double size;
  const _Dot(this.size);
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: 0.5),
    ),
  );
}

// ---------------- profile setup ----------------

class _Preset {
  final ReminderKind kind;
  int hour;
  int minute;
  bool on;
  _Preset(this.kind, this.hour, this.minute, this.on);
}

class _ProfileSetup extends StatefulWidget {
  final VoidCallback onDone;
  const _ProfileSetup({super.key, required this.onDone});
  @override
  State<_ProfileSetup> createState() => _ProfileSetupState();
}

class _ProfileSetupState extends State<_ProfileSetup> {
  static const _steps = 4;
  final _pc = PageController();
  int _page = 0; // 0..3 steps, 4 = done
  final _name = TextEditingController();
  final _low = TextEditingController();
  final _high = TextEditingController();
  GlucoseUnit _unit = GlucoseUnit.mgdl;
  String _type = '';
  String? _rangeError;
  bool _saving = false;
  String? _saveError;
  final _presets = [
    _Preset(ReminderKind.fasting, 8, 0, true),
    _Preset(ReminderKind.afterMeal, 14, 30, false),
    _Preset(ReminderKind.bedtime, 22, 0, true),
  ];

  @override
  void dispose() {
    _pc.dispose();
    _name.dispose();
    _low.dispose();
    _high.dispose();
    super.dispose();
  }

  void _go(int p) {
    FocusScope.of(context).unfocus();
    setState(() => _page = p);
    _pc.animateToPage(
      p,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  bool _validateRange(T t) {
    final lo = _low.text.trim(), hi = _high.text.trim();
    if (lo.isEmpty && hi.isEmpty) {
      setState(() => _rangeError = null);
      return true;
    }
    if (lo.isEmpty || hi.isEmpty) {
      setState(() => _rangeError = t.bothOrNone);
      return false;
    }
    final l = double.tryParse(lo.replaceAll(',', '.')),
        h = double.tryParse(hi.replaceAll(',', '.'));
    if (l == null || h == null || l <= 0 || l >= h) {
      setState(() => _rangeError = t.invalidRange);
      return false;
    }
    setState(() => _rangeError = null);
    return true;
  }

  Future<void> _finish() async {
    final app = context.read<AppState>();
    final t = T(app.settings.arabic);
    if (!_validateRange(t)) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      var s = app.settings.copyWith(
        unit: _unit,
        patientName: _name.text.trim(),
        diabetesType: _type,
        onboarded: true,
      );
      final lo = double.tryParse(_low.text.trim().replaceAll(',', '.'));
      final hi = double.tryParse(_high.text.trim().replaceAll(',', '.'));
      if (lo != null && hi != null) {
        s = s.copyWith(lowMgdl: s.fromDisplay(lo), highMgdl: s.fromDisplay(hi));
      }
      await app.setSettings(s);
      var n = 0;
      for (final p in _presets.where((p) => p.on)) {
        await app.addReminder(
          Reminder(
            id: AppState.newReminderId() + n++,
            hour: p.hour,
            minute: p.minute,
            kind: p.kind,
          ),
        );
      }
      if (mounted) {
        setState(() => _saving = false);
        _go(4);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = t.saveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    final t = T(s.arabic);
    final done = _page == 4;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (!done)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (_page > 0)
                          IconButton(
                            onPressed: () => _go(_page - 1),
                            icon: const Icon(Icons.arrow_back_rounded),
                            tooltip: t.back,
                          )
                        else
                          const SizedBox(width: 48, height: 48),
                        Expanded(
                          child: Center(
                            child: Text(
                              t.stepOf(_page + 1, _steps),
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: (_page + 1) / _steps),
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(value: v, minHeight: 6),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              key: const ValueKey('setupPages'),
              child: PageView(
                controller: _pc,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _stepName(t, s, app),
                  _stepUnit(t),
                  _stepTarget(t),
                  _stepReminders(t, app),
                  _stepDone(t),
                ],
              ),
            ),
            if (!done)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  children: [
                    if (_saveError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _saveError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        if (_page == 2)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                end: 12,
                              ),
                              child: OutlinedButton(
                                onPressed: () {
                                  _low.clear();
                                  _high.clear();
                                  setState(() => _rangeError = null);
                                  _go(3);
                                },
                                child: Text(t.skip),
                              ),
                            ),
                          ),
                        Expanded(
                          flex: 2,
                          child: GradButton(
                            loading: _saving,
                            onPressed: () {
                              if (_page == 2 && !_validateRange(t)) return;
                              _page == 3 ? _finish() : _go(_page + 1);
                            },
                            child: Text(_page == 3 ? t.finish : t.next),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _title(
    BuildContext context,
    IconData icon,
    String title,
    String body,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          gradient: Brand.gradient,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(icon, color: Colors.white),
      ),
      const SizedBox(height: 18),
      Text(
        title,
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      Text(
        body,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.5,
        ),
      ),
      const SizedBox(height: 24),
    ],
  );

  Widget _stepName(T t, AppSettings s, AppState app) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      _title(context, Icons.person_rounded, t.whatsYourName, t.nameExplain),
      TextField(
        controller: _name,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          hintText: t.nameHint,
          prefixIcon: const Icon(Icons.badge_outlined),
        ),
      ),
      const SectionTitle(''),
      Text(t.langPick, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      SegmentedButton<bool>(
        segments: [
          ButtonSegment(value: true, label: Text(t.arabicLabel)),
          ButtonSegment(value: false, label: Text(t.englishLabel)),
        ],
        selected: {s.arabic},
        onSelectionChanged: (v) => app.setSettings(s.copyWith(arabic: v.first)),
      ),
    ],
  );

  Widget _stepUnit(T t) {
    final types = {
      'type1': t.type1,
      'type2': t.type2,
      'gestational': t.gestational,
      'other': t.otherType,
      '': t.preferNot,
    };
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _title(context, Icons.straighten_rounded, t.yourUnit, t.unitExplain),
        SegmentedButton<GlucoseUnit>(
          segments: const [
            ButtonSegment(value: GlucoseUnit.mgdl, label: Text('mg/dL')),
            ButtonSegment(value: GlucoseUnit.mmol, label: Text('mmol/L')),
          ],
          selected: {_unit},
          onSelectionChanged: (v) => setState(() => _unit = v.first),
        ),
        const SizedBox(height: 28),
        Text(
          t.diabetesTypeQ,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(t.typeExplain, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in types.entries)
              ChoiceChip(
                label: Text(e.value),
                selected: _type == e.key,
                onSelected: (_) => setState(() => _type = e.key),
              ),
          ],
        ),
      ],
    );
  }

  Widget _stepTarget(T t) {
    final unit = _unit == GlucoseUnit.mgdl ? 'mg/dL' : 'mmol/L';
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _title(
          context,
          Icons.flag_rounded,
          t.targetStepTitle,
          t.targetStepBody,
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _low,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: '${t.lowLimit} ($unit)'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _high,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: '${t.highLimit} ($unit)',
                ),
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _rangeError == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _rangeError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 16),
        Text(t.disclaimer, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Future<void> _pickTime(_Preset p) async {
    final tm = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: p.hour, minute: p.minute),
    );
    if (tm != null) {
      setState(() {
        p.hour = tm.hour;
        p.minute = tm.minute;
        p.on = true;
      });
    }
  }

  Widget _stepReminders(T t, AppState app) {
    final anyOn = _presets.any((p) => p.on);
    final perm = app.permission;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _title(
          context,
          Icons.notifications_rounded,
          t.remindersStepTitle,
          t.remindersStepBody,
        ),
        for (final p in _presets)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsetsDirectional.only(
                  start: 16,
                  end: 8,
                ),
                title: Text(
                  t.kind(p.kind),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  TimeOfDay(hour: p.hour, minute: p.minute).format(context),
                ),
                onTap: () => _pickTime(p),
                trailing: Switch(
                  value: p.on,
                  onChanged: (v) => setState(() => p.on = v),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (anyOn) _permissionBox(t, app, perm),
      ],
    );
  }

  Widget _permissionBox(T t, AppState app, NotifPermission perm) {
    final cs = Theme.of(context).colorScheme;
    Widget row(IconData i, String text, Color c) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(i, color: c),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
      ],
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: switch (perm) {
        NotifPermission.granted => row(
          Icons.check_circle_rounded,
          t.notifAllowed,
          Colors.green.shade700,
        ),
        NotifPermission.unsupported => row(
          Icons.info_outline_rounded,
          t.notifUnsupported,
          cs.onSurfaceVariant,
        ),
        NotifPermission.denied => Column(
          key: const ValueKey('den'),
          children: [
            OutlinedButton.icon(
              onPressed: app.requestPermission,
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(t.allowNotifications),
            ),
            const SizedBox(height: 8),
            Text(t.reminderNote, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      },
    );
  }

  Widget _stepDone(T t) {
    final name = _name.text.trim();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _page == 4 ? 1 : 0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, v, _) => Transform.scale(
                scale: v.clamp(0.0, 1.2),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Brand.gradient,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 68,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              t.allSet,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              t.allSetBody(name),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 40),
            GradButton(onPressed: widget.onDone, child: Text(t.openApp)),
          ],
        ),
      ),
    );
  }
}
