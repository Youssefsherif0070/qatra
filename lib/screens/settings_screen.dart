import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/reading.dart';
import '../models/settings.dart';
import '../providers/app_state.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _name;
  late final TextEditingController _low;
  late final TextEditingController _high;
  String? _rangeError;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>().settings;
    _name = TextEditingController(text: s.patientName);
    _low = TextEditingController(
      text: s.lowMgdl == null ? '' : s.format(s.lowMgdl!),
    );
    _high = TextEditingController(
      text: s.highMgdl == null ? '' : s.format(s.highMgdl!),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _low.dispose();
    _high.dispose();
    super.dispose();
  }

  void _syncRangeFields(AppSettings s) {
    _low.text = s.lowMgdl == null ? '' : s.format(s.lowMgdl!);
    _high.text = s.highMgdl == null ? '' : s.format(s.highMgdl!);
  }

  void _applyRange(AppState app) {
    final s = app.settings;
    final lo = double.tryParse(_low.text.replaceAll(',', '.'));
    final hi = double.tryParse(_high.text.replaceAll(',', '.'));
    final t = T(s.arabic);
    if (_low.text.trim().isEmpty && _high.text.trim().isEmpty) {
      setState(() => _rangeError = null);
      app.setSettings(s.copyWith(clearTargets: true));
      return;
    }
    if (_low.text.trim().isEmpty || _high.text.trim().isEmpty) {
      setState(() => _rangeError = t.bothOrNone);
      return;
    }
    if (lo == null || hi == null || s.fromDisplay(lo) >= s.fromDisplay(hi)) {
      setState(() => _rangeError = t.invalidRange);
      return;
    }
    setState(() => _rangeError = null);
    app.setSettings(
      s.copyWith(lowMgdl: s.fromDisplay(lo), highMgdl: s.fromDisplay(hi)),
    );
  }

  Widget _card(List<Widget> children) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.settings;
    final t = T(s.arabic);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const QatraMark(size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.appTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    t.appVersionNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        SectionTitle(t.profile),
        _card([
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: t.patientName,
              prefixIcon: const Icon(Icons.badge_outlined),
            ),
            onChanged: (v) => app.setSettings(s.copyWith(patientName: v)),
          ),
          const SizedBox(height: 16),
          Text(t.unit, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          SegmentedButton<GlucoseUnit>(
            segments: const [
              ButtonSegment(value: GlucoseUnit.mgdl, label: Text('mg/dL')),
              ButtonSegment(value: GlucoseUnit.mmol, label: Text('mmol/L')),
            ],
            selected: {s.unit},
            onSelectionChanged: (v) {
              final n = s.copyWith(unit: v.first);
              app
                  .setSettings(n)
                  .then((_) => setState(() => _syncRangeFields(n)));
            },
          ),
          const SizedBox(height: 16),
          Text(t.targetRange, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _low,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: t.lowLimit,
                    suffixText: s.unitLabel,
                  ),
                  onChanged: (_) => _applyRange(app),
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
                    labelText: t.highLimit,
                    suffixText: s.unitLabel,
                  ),
                  onChanged: (_) => _applyRange(app),
                ),
              ),
            ],
          ),
          if (_rangeError != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _rangeError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 8),
          Text(t.diabetesTypeQ, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children:
                {
                      'type1': t.type1,
                      'type2': t.type2,
                      'gestational': t.gestational,
                      'other': t.otherType,
                      '': t.preferNot,
                    }.entries
                    .map(
                      (e) => ChoiceChip(
                        label: Text(e.value),
                        selected: s.diabetesType == e.key,
                        onSelected: (_) =>
                            app.setSettings(s.copyWith(diabetesType: e.key)),
                      ),
                    )
                    .toList(),
          ),
        ]),
        SectionTitle(t.appearance),
        _card([
          SwitchListTile(
            title: Text(t.language),
            value: s.arabic,
            onChanged: (v) => app.setSettings(s.copyWith(arabic: v)),
          ),
          SwitchListTile(
            title: Text(t.darkMode),
            value: s.dark,
            onChanged: (v) => app.setSettings(s.copyWith(dark: v)),
          ),
        ]),
        SectionTitle(t.data),
        _card([
          ListTile(
            key: const Key('introReset'),
            leading: const Icon(Icons.waving_hand_outlined),
            title: Text(
              s.arabic ? 'اعرض المقدمة تاني' : 'Show the intro again',
            ),
            subtitle: Text(
              s.arabic
                  ? 'هتظهر عند فتح التطبيق المرة الجاية'
                  : 'Shown next time you open the app',
            ),
            onTap: () {
              app.setSettings(s.copyWith(onboarded: false));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    s.arabic
                        ? 'تمام، هتظهر المرة الجاية'
                        : 'Done, it will show next launch',
                  ),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.science_outlined),
            title: Text(t.sampleData),
            onTap: () async {
              final rnd = Random(7);
              final now = DateTime.now();
              for (var d = 0; d < 30; d++) {
                for (final (h, c) in [
                  (7, MealContext.fasting),
                  (14, MealContext.afterMeal),
                  (22, MealContext.bedtime),
                ]) {
                  final day = now.subtract(Duration(days: d));
                  await app.add(
                    Reading(
                      id: '${AppState.newId()}-$d-$h',
                      mgdl:
                          (c == MealContext.fasting ? 105 : 150) +
                          rnd.nextInt(70) -
                          25.0,
                      time: DateTime(
                        day.year,
                        day.month,
                        day.day,
                        h,
                        rnd.nextInt(40),
                      ),
                      context: c,
                    ),
                  );
                }
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(t.sampleDone)));
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: Text(t.clearData),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  content: Text(t.clearConfirm),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(t.cancel),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(t.delete),
                    ),
                  ],
                ),
              );
              if (ok == true) await app.clearAll();
            },
          ),
        ]),
        SectionTitle(t.about),
        _card([
          Text(
            t.demoNotice,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(t.privacy, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(t.disclaimer, style: Theme.of(context).textTheme.bodySmall),
        ]),
      ],
    );
  }
}
