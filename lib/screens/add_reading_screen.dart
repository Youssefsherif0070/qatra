import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/reading.dart';
import '../providers/app_state.dart';
import 'common.dart';
import '../widgets/common.dart' show GradButton;

class AddReadingScreen extends StatefulWidget {
  final Reading? existing;
  const AddReadingScreen({super.key, this.existing});
  @override
  State<AddReadingScreen> createState() => _AddReadingScreenState();
}

class _AddReadingScreenState extends State<AddReadingScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _value;
  late final TextEditingController _note;
  late DateTime _time;
  late MealContext _ctx;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>().settings;
    final e = widget.existing;
    _value = TextEditingController(text: e == null ? '' : s.format(e.mgdl));
    _note = TextEditingController(text: e?.note ?? '');
    _time = e?.time ?? DateTime.now();
    _ctx = e?.context ?? MealContext.other;
  }

  @override
  void dispose() {
    _value.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _time,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d == null || !mounted) return;
    final tm = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_time),
    );
    if (tm == null) return;
    setState(
      () => _time = DateTime(d.year, d.month, d.day, tm.hour, tm.minute),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    final app = context.read<AppState>();
    final t = T(app.settings.arabic);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final s = app.settings;
    final v = double.parse(
      _value.text.trim().replaceAll(',', '.').replaceAll('٫', '.'),
    );
    final mg = s.fromDisplay(v);
    final e = widget.existing;
    final r = Reading(
      id: e?.id ?? AppState.newId(),
      mgdl: mg,
      time: _time,
      context: _ctx,
      note: _note.text.trim(),
    );
    try {
      if (e == null) {
        await app.add(r);
      } else {
        await app.update(r);
      }
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(t.saveFailed)));
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().settings;
    final t = T(s.arabic);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? t.addReading : t.editReading),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _value,
              autofocus: widget.existing == null,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                labelText: '${t.value} (${s.unitLabel})',
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 16,
                ),
              ),
              validator: (x) {
                final v = double.tryParse(
                  (x ?? '').trim().replaceAll(',', '.').replaceAll('٫', '.'),
                );
                if (v == null || v <= 0) return t.invalidValue;
                final mg = s.fromDisplay(v);
                // Meters read roughly 20-600 mg/dL. Guards against typos like 1200 or 0.5.
                if (mg < 10 || mg > 1000) return t.unusualValue;
                return null;
              },
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.event_rounded),
                title: Text(t.dateTime),
                subtitle: Text(dateTimeFmt.format(_time)),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: _pickDateTime,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final c in MealContext.values)
                  ChoiceChip(
                    label: Text(t.ctx(c)),
                    selected: _ctx == c,
                    onSelected: (_) => setState(() => _ctx = c),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              maxLines: 2,
              decoration: InputDecoration(labelText: t.note),
            ),
            const SizedBox(height: 24),
            GradButton(
              onPressed: _save,
              loading: _saving,
              icon: Icons.check_rounded,
              child: Text(t.save),
            ),
            if (widget.existing != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _saving
                    ? null
                    : () async {
                        final app = context.read<AppState>();
                        await app.remove(widget.existing!.id);
                        if (context.mounted) Navigator.pop(context);
                      },
                icon: const Icon(Icons.delete_outline),
                label: Text(t.delete),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
