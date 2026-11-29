import 'package:flutter/material.dart';

import '../widgets/med_visuals.dart';
import '../services/fmt.dart';
import '../l10n/today_strings.dart';

import 'package:provider/provider.dart';

import '../l10n/med_strings.dart';
import '../l10n/strings.dart';
import '../models/medication.dart';
import '../providers/app_state.dart';
import '../providers/medication_controller.dart';
import '../services/notifications.dart';
import '../widgets/app_widgets.dart';
import '../widgets/common.dart';

/// Add or edit a medicine. Validates every field before saving.
class MedicationFormScreen extends StatefulWidget {
  final Medication? existing;
  const MedicationFormScreen({super.key, this.existing});
  @override
  State<MedicationFormScreen> createState() => _MedicationFormScreenState();
}

class _MedicationFormScreenState extends State<MedicationFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  final _nameFocus = FocusNode();
  late final TextEditingController _dose;
  late final TextEditingController _notes;
  late List<int> _times;
  late Set<int> _days;
  late bool _specific;
  late DateTime _start;
  DateTime? _end;
  late bool _remind;
  int _step = 0;
  late MedType _type;
  late int _color;
  bool _saving = false;
  bool _submitted = false;
  String? _timeError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _dose = TextEditingController(text: e?.dosage ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _times = [
      ...(e?.times ?? const [8 * 60]),
    ];
    _specific = e != null && !e.everyDay;
    _days = {...(e?.weekdays ?? const <int>{})};
    _start = e?.start ?? Medication.dateOnly(DateTime.now());
    _end = e?.end;
    _remind = e?.remindersOn ?? true;
    _type = e?.type ?? MedType.pill;
    _color = e?.color ?? medColors.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    _dose.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Changes the first number in the dose text by one step (user-driven only).
  void _bumpDose(int d) {
    final txt = _dose.text;
    final m = RegExp(r'\d+(\.\d+)?').firstMatch(txt);
    String out;
    if (m == null) {
      if (d < 0) return;
      out = '1${txt.isEmpty ? '' : ' $txt'}';
    } else {
      final v = double.parse(m.group(0)!) + d * (m.group(1) != null ? 0.5 : 1);
      if (v <= 0) return;
      final n = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
      out = txt.replaceRange(m.start, m.end, n);
    }
    if (out.length > 40) return;
    setState(() => _dose.text = out);
  }

  void _addPreset(T t, int m) {
    if (_times.contains(m)) {
      setState(() => _timeError = t.errTimeDup);
      return;
    }
    if (_times.length >= Medication.maxTimes) {
      setState(() => _timeError = t.errTimeMax(Medication.maxTimes));
      return;
    }
    setState(() {
      _times = [..._times, m]..sort();
      _timeError = null;
    });
  }

  Future<void> _addTime(T t) async {
    if (_times.length >= Medication.maxTimes) {
      setState(() => _timeError = t.errTimeMax(Medication.maxTimes));
      return;
    }
    final last = _times.isEmpty ? 8 * 60 : _times.last;
    final p = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (last ~/ 60 + 4) % 24, minute: last % 60),
    );
    if (p == null) return;
    final m = p.hour * 60 + p.minute;
    setState(() {
      if (_times.contains(m)) {
        _timeError = t.errTimeDup;
      } else {
        _times = [..._times, m]..sort();
        _timeError = null;
      }
    });
  }

  Future<void> _pickDate({required bool start}) async {
    final base = start ? _start : (_end ?? _start);
    final d = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d == null) return;
    setState(
      () => start
          ? _start = Medication.dateOnly(d)
          : _end = Medication.dateOnly(d),
    );
  }

  /// One sentence that always shows what will be saved.
  String _summary(T t) {
    final sep = t.ar ? '، ' : ', ';
    final times = _times.map((m) => fmtMinute(m, t.ar)).join(sep);
    final days = !_specific || _days.isEmpty || _days.length == 7
        ? t.everyDay
        : ([..._days]..sort()).map(t.dayShort).join(sep);
    final parts = [
      if (_times.isNotEmpty) t.timesPerDay(_times.length),
      if (_times.isNotEmpty) times,
      days,
      t.summaryFrom(fmtLongDate(_start, t.ar)),
      if (_end != null) t.summaryUntil(fmtLongDate(_end!, t.ar)),
    ];
    return parts.join(' · ');
  }

  String? get _daysError => _specific && _days.isEmpty ? 'days' : null;
  String? get _endError =>
      _end != null && _end!.isBefore(_start) ? 'end' : null;

  void _next() {
    if (_step == 0 && !_form.currentState!.validate()) return;
    setState(() => _step++);
  }

  Future<void> _save() async {
    final app = context.read<AppState>();
    final t = T(app.settings.arabic);
    setState(() => _submitted = true);
    // Fields of other steps are not mounted: check them here and jump to the first bad step.
    if (Medication.validateName(_name.text) != null) {
      setState(() => _step = 0);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _form.currentState?.validate(),
      );
      return;
    }
    if (_times.isEmpty || _daysError != null) {
      setState(() => _step = 2);
      return;
    }
    if (_endError != null) setState(() => _step = 3);
    final okForm = _form.currentState!.validate();
    if (!okForm || _times.isEmpty || _daysError != null || _endError != null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(t.errCheckFields)));
      return;
    }
    if (_saving) return;
    final ctrl = context.read<MedicationController>();
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    try {
      final e = widget.existing;
      final med = Medication(
        id: e?.id ?? MedicationController.newId(),
        nid: e?.nid ?? MedicationController.newNid(),
        name: _name.text.trim(),
        dosage: _dose.text.trim(),
        times: [..._times]..sort(),
        weekdays: _specific ? {..._days} : const {},
        start: _start,
        end: _end,
        notes: _notes.text.trim(),
        remindersOn: _remind,
        type: _type,
        color: _color,
        pauses: e?.pauses ?? const [],
      );
      if (e == null) {
        await ctrl.add(med);
      } else {
        await ctrl.update(med);
      }
      // First medicine with reminders on: ask for notification permission (this is a user tap).
      if (_remind && app.permission == NotifPermission.denied) {
        await app.requestPermission();
      }
      if (!mounted) return;
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(t.medSaved)));
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        messenger.showSnackBar(SnackBar(content: Text(t.saveFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = T(app.settings.arabic);
    final cs = Theme.of(context).colorScheme;
    final ml = MaterialLocalizations.of(context);
    final label = Theme.of(context).textTheme.labelLarge;

    Widget section(String title, Widget child) => Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: label?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );

    Widget err(String s) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(s, style: TextStyle(color: cs.error, fontSize: 12.5)),
    );

    Widget dateTile(
      String title,
      String value,
      VoidCallback onTap, {
      Widget? trailing,
    }) => InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: title,
          suffixIcon: trailing ?? const Icon(Icons.event_rounded),
        ),
        child: Text(value),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? t.addMedicine : t.editMedicine),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            key: const Key('stepProgress'),
            value: (_step + 1) / 4,
            minHeight: 4,
          ),
        ),
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          key: ValueKey(_step),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 14, top: 4),
                child: Text(
                  t.stepTitle(_step),
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              ..._only(_step, [
                const _Step(0),
                Text(
                  t.medTypeLabel,
                  style: label?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final ty in MedType.values)
                      Semantics(
                        button: true,
                        selected: ty == _type,
                        label: t.typeName(ty),
                        excludeSemantics: true,
                        child: InkWell(
                          key: Key('type_${ty.name}'),
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => setState(() => _type = ty),
                          child: Container(
                            width: 92,
                            constraints: const BoxConstraints(minHeight: 76),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: ty == _type
                                  ? Color(_color).withValues(alpha: 0.16)
                                  : cs.surface,
                              border: Border.all(
                                color: ty == _type
                                    ? Color(_color)
                                    : cs.outlineVariant,
                                width: ty == _type ? 2 : 1,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  typeIcon(ty),
                                  color: medInk(context, Color(_color)),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  t.typeName(ty),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  t.medColorLabel,
                  style: label?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final c in medColors)
                      Semantics(
                        button: true,
                        selected: c == _color,
                        label: t.medColorLabel,
                        excludeSemantics: true,
                        child: InkWell(
                          key: Key('color_${c.toRadixString(16)}'),
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() => _color = c),
                          child: Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Color(c),
                                shape: BoxShape.circle,
                                border: c == _color
                                    ? Border.all(color: cs.onSurface, width: 3)
                                    : null,
                              ),
                              child: c == _color
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                RawAutocomplete<String>(
                  textEditingController: _name,
                  focusNode: _nameFocus,
                  optionsBuilder: (v) {
                    final q = v.text.trim().toLowerCase();
                    if (q.isEmpty) return const Iterable<String>.empty();
                    final names = context
                        .read<MedicationController>()
                        .medications
                        .map((m) => m.name)
                        .toSet();
                    return names.where(
                      (n) =>
                          n.toLowerCase().contains(q) && n.toLowerCase() != q,
                    );
                  },
                  optionsViewBuilder: (ctx, onSel, opts) => Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Material(
                      elevation: 4,
                      borderRadius: BorderRadius.circular(12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxHeight: 180,
                          maxWidth: 320,
                        ),
                        child: ListView(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          children: [
                            for (final o in opts)
                              ListTile(
                                key: Key('sugg_$o'),
                                dense: true,
                                leading: const Icon(
                                  Icons.history_rounded,
                                  size: 18,
                                ),
                                title: Text(o),
                                onTap: () => onSel(o),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  fieldViewBuilder: (ctx, c, f, _) => TextFormField(
                    key: const Key('medName'),
                    controller: c,
                    focusNode: f,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: t.medName,
                      prefixIcon: const Icon(Icons.medication_rounded),
                    ),
                    validator: (v) =>
                        switch (Medication.validateName(v ?? '')) {
                          'name' => t.errName,
                          'nameLong' => t.errNameLong,
                          _ => null,
                        },
                  ),
                ),
                const SizedBox(height: 14),
                const _Step(1),
                Row(
                  children: [
                    IconButton.outlined(
                      key: const Key('doseMinus'),
                      tooltip: '-',
                      onPressed: () => _bumpDose(-1),
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: const Key('medDose'),
                        controller: _dose,
                        maxLength: 40,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: t.dosage,
                          hintText: t.dosageHint,
                          prefixIcon: const Icon(Icons.scale_rounded),
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      key: const Key('dosePlus'),
                      tooltip: '+',
                      onPressed: () => _bumpDose(1),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const _Step(2),
                section(
                  t.timesLabel,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final m in _times)
                            InputChip(
                              key: Key('time$m'),
                              avatar: const Icon(
                                Icons.schedule_rounded,
                                size: 18,
                              ),
                              label: Text(
                                ml.formatTimeOfDay(
                                  TimeOfDay(hour: m ~/ 60, minute: m % 60),
                                ),
                              ),
                              onDeleted: () => setState(() {
                                _times = _times.where((x) => x != m).toList();
                                _timeError = null;
                              }),
                            ),
                          ActionChip(
                            key: const Key('addTime'),
                            avatar: const Icon(Icons.add_rounded, size: 18),
                            label: Text(t.addTime),
                            onPressed: () => _addTime(t),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final p in [
                            (8 * 60, t.ar ? 'الصبح' : 'Morning'),
                            (13 * 60, t.ar ? 'الضهر' : 'Noon'),
                            (18 * 60, t.ar ? 'المغرب' : 'Evening'),
                            (22 * 60, t.ar ? 'قبل النوم' : 'Bedtime'),
                          ])
                            ActionChip(
                              key: Key('preset${p.$1}'),
                              label: Text(p.$2),
                              onPressed: () => _addPreset(t, p.$1),
                            ),
                        ],
                      ),
                      if (_timeError != null) err(_timeError!),
                      if (_submitted && _times.isEmpty) err(t.errTimes),
                    ],
                  ),
                ),
                section(
                  t.frequency,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ChoiceRow<bool>(
                        options: [
                          (value: false, label: t.everyDay, icon: null),
                          (value: true, label: t.specificDays, icon: null),
                        ],
                        selected: _specific,
                        onChanged: (v) => setState(() => _specific = v),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        alignment: Alignment.topCenter,
                        child: _specific
                            ? Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Row(
                                  children: [
                                    for (final d in t.dayOrder)
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 2,
                                          ),
                                          child: Semantics(
                                            button: true,
                                            selected: _days.contains(d),
                                            label: t.dayShort(d),
                                            excludeSemantics: true,
                                            child: InkWell(
                                              key: Key('day$d'),
                                              customBorder:
                                                  const CircleBorder(),
                                              onTap: () => setState(
                                                () => _days.contains(d)
                                                    ? _days.remove(d)
                                                    : _days.add(d),
                                              ),
                                              child: AspectRatio(
                                                aspectRatio: 1,
                                                child: Container(
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: _days.contains(d)
                                                        ? cs.primary
                                                        : null,
                                                    border: Border.all(
                                                      color: _days.contains(d)
                                                          ? cs.primary
                                                          : cs.outlineVariant,
                                                    ),
                                                  ),
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                            3,
                                                          ),
                                                      child: Text(
                                                        t.dayShort(d),
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color:
                                                              _days.contains(d)
                                                              ? cs.onPrimary
                                                              : cs.onSurface,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                      if (_submitted && _daysError != null) err(t.errDays),
                    ],
                  ),
                ),
                const _Step(3),
                section(
                  '${t.startDate} / ${t.endDate}',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      dateTile(
                        t.startDate,
                        ml.formatMediumDate(_start),
                        () => _pickDate(start: true),
                      ),
                      const SizedBox(height: 12),
                      dateTile(
                        t.endDate,
                        _end == null ? t.noEndDate : ml.formatMediumDate(_end!),
                        () => _pickDate(start: false),
                        trailing: _end == null
                            ? const Icon(Icons.event_rounded)
                            : IconButton(
                                tooltip: t.clearEnd,
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => setState(() => _end = null),
                              ),
                      ),
                      if (_submitted && _endError != null) err(t.errEnd),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  key: const Key('medNotes'),
                  controller: _notes,
                  maxLines: 3,
                  minLines: 2,
                  maxLength: 200,
                  decoration: InputDecoration(
                    labelText: t.notesOpt,
                    alignLabelWithHint: true,
                  ),
                ),
                Card(
                  child: SwitchListTile(
                    key: const Key('remindSwitch'),
                    value: _remind,
                    onChanged: (v) => setState(() => _remind = v),
                    title: Text(t.remindMe),
                    subtitle: Text(t.remindMeSub),
                    secondary: const Icon(Icons.notifications_active_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  t.medDisclaimer,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: cs.onSurfaceVariant, height: 1.5),
                ),
              ]),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _summary(t),
                  key: const Key('liveSummary'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              Row(
                children: [
                  if (_step > 0)
                    TextButton.icon(
                      key: const Key('backStep'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: () => setState(() => _step--),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: Text(t.stepBack),
                    ),
                  Expanded(
                    child: Text(
                      t.stepOf(_step + 1, 4),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  if (_step < 3)
                    FilledButton.tonalIcon(
                      key: const Key('nextStep'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: _next,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: Text(t.stepNext),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              GradButton(
                key: const Key('saveMed'),
                onPressed: _save,
                loading: _saving,
                child: Text(t.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.n);
  final int n;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Keeps only the widgets that follow the marker for [step].
List<Widget> _only(int step, List<Widget> all) {
  final out = <Widget>[];
  var cur = -1;
  for (final w in all) {
    if (w is _Step) {
      cur = w.n;
      continue;
    }
    if (cur == step) out.add(w);
  }
  return out;
}
