import 'package:flutter/material.dart';

import '../../app/bootstrap.dart';
import '../../app/theme.dart';
import '../../application/reminder_coordinator.dart';
import '../../core/time_utils.dart';
import '../../core/validation.dart';
import '../../data/models/medicine.dart';
import '../../data/models/reminder.dart';

/// Add / edit one reminder.
///
/// New reminder: pick an existing medicine or create one inline.
/// Editing: the medicine is fixed here (edit its details in the Medicines tab).
class ReminderEditorPage extends StatefulWidget {
  const ReminderEditorPage({super.key, required this.deps, this.editing});

  final AppDependencies deps;
  final ReminderWithMedicine? editing;

  @override
  State<ReminderEditorPage> createState() => _ReminderEditorPageState();
}

class _ReminderEditorPageState extends State<ReminderEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _dose = TextEditingController();
  final _notes = TextEditingController();

  List<Medicine> _medicines = const [];
  int? _medicineId;
  bool _newMedicine = false;
  bool _loading = true;
  bool _saving = false;

  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);
  int _mask = kAllWeekdaysMask;
  bool _enabled = true;

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    if (e != null) {
      _medicineId = e.medicineId;
      _time = TimeOfDay(hour: e.reminder.hour, minute: e.reminder.minute);
      _mask = e.reminder.weekdayMask;
      _enabled = e.reminder.enabled;
    }
    _loadMedicines();
  }

  Future<void> _loadMedicines() async {
    try {
      final list = await widget.deps.reminderCoordinator.activeMedicines();
      if (!mounted) return;
      setState(() {
        _medicines = list;
        if (!_isEditing && list.isEmpty) _newMedicine = true;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Could not load medicines (database error).');
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (_newMedicine && !_formKey.currentState!.validate()) return;
    if (!_newMedicine && _medicineId == null) {
      _toast('Choose a medicine');
      return;
    }
    if (_mask == 0) {
      _toast('Choose at least one weekday');
      return;
    }
    setState(() => _saving = true);
    final coordinator = widget.deps.reminderCoordinator;
    try {
      final int medicineId;
      if (_isEditing) {
        medicineId = widget.editing!.medicineId;
      } else if (_newMedicine) {
        medicineId = await coordinator.createMedicine(
          MedicineInput(name: _name.text, doseText: _dose.text, notes: _notes.text),
        );
      } else {
        medicineId = _medicineId!;
      }
      final input = ReminderInput(
        medicineId: medicineId,
        hour: _time.hour,
        minute: _time.minute,
        weekdayMask: _mask,
        enabled: _enabled,
      );
      final outcome = _isEditing
          ? await coordinator.updateReminder(widget.editing!.id, input)
          : await coordinator.createReminder(input);
      widget.deps.refresh.bump();
      if (!mounted) return;
      Navigator.of(context).pop(outcome);
    } on ValidationException catch (e) {
      if (mounted) _toast(e.message);
    } catch (_) {
      if (mounted) _toast('Could not save (database error). Nothing was changed.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this reminder?'),
        content: const Text(
          'Future alerts stop. Past records stay in History. The medicine itself is kept.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: ctx.mint.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.deps.reminderCoordinator.deleteReminder(widget.editing!.id);
      widget.deps.refresh.bump();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) _toast('Could not delete (database error).');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mint = context.mint;
    final editing = widget.editing;

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit reminder' : 'New reminder')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(Space.l),
                children: [
                  Text('Medicine', style: theme.textTheme.titleMedium),
                  const SizedBox(height: Space.s),
                  if (_isEditing)
                    Card(
                      child: ListTile(
                        title: Text(editing!.medicineName),
                        subtitle: Text(
                          editing!.doseText.isEmpty ? 'No dose description' : editing.doseText,
                        ),
                        trailing: const Icon(Icons.lock_outline),
                      ),
                    )
                  else ...[
                    Wrap(
                      spacing: Space.s,
                      runSpacing: Space.s,
                      children: [
                        for (final m in _medicines)
                          ChoiceChip(
                            label: Text(m.name),
                            selected: !_newMedicine && _medicineId == m.id,
                            selectedColor: mint.accentStrong,
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                              color: (!_newMedicine && _medicineId == m.id) ? Colors.white : mint.textPrimary,
                            ),
                            onSelected: (_) => setState(() {
                              _newMedicine = false;
                              _medicineId = m.id;
                            }),
                          ),
                        ChoiceChip(
                          avatar: Icon(Icons.add, size: 18, color: _newMedicine ? Colors.white : mint.accentStrong),
                          label: const Text('New medicine'),
                          selected: _newMedicine,
                          selectedColor: mint.accentStrong,
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(color: _newMedicine ? Colors.white : mint.textPrimary),
                          onSelected: (_) => setState(() => _newMedicine = true),
                        ),
                      ],
                    ),
                    if (_newMedicine) ...[
                      const SizedBox(height: Space.l),
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        maxLength: kNameMax,
                        decoration: const InputDecoration(labelText: 'Medicine name'),
                        validator: validateMedicineName,
                      ),
                      const SizedBox(height: Space.s),
                      TextFormField(
                        controller: _dose,
                        maxLength: kDoseMax,
                        decoration: const InputDecoration(
                          labelText: 'Dose description (optional)',
                          helperText: 'Your own words, for example "1 tablet". MediLog gives no dosing advice.',
                          helperMaxLines: 2,
                        ),
                        validator: validateDoseText,
                      ),
                      const SizedBox(height: Space.s),
                      TextFormField(
                        controller: _notes,
                        maxLength: kNotesMax,
                        maxLines: 3,
                        decoration: const InputDecoration(labelText: 'Notes (optional)'),
                        validator: validateNotes,
                      ),
                    ],
                  ],
                  const SizedBox(height: Space.xl),
                  Text('Time', style: theme.textTheme.titleMedium),
                  const SizedBox(height: Space.s),
                  OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time),
                    label: Text(_time.format(context), style: theme.textTheme.headlineSmall),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(64)),
                  ),
                  const SizedBox(height: Space.xl),
                  Row(
                    children: [
                      Expanded(child: Text('Repeat', style: theme.textTheme.titleMedium)),
                      TextButton(
                        onPressed: () => setState(() => _mask = kAllWeekdaysMask),
                        child: const Text('Every day'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: Space.s,
                    runSpacing: Space.s,
                    children: [
                      for (var d = 1; d <= 7; d++)
                        FilterChip(
                          label: Text(kWeekdayShort[d - 1]),
                          selected: maskIncludes(_mask, d),
                          selectedColor: mint.accentStrong,
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(
                            color: maskIncludes(_mask, d) ? Colors.white : mint.textPrimary,
                          ),
                          onSelected: (on) => setState(
                            () => _mask = on ? (_mask | weekdayBit(d)) : (_mask & ~weekdayBit(d)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Reminder on'),
                    value: _enabled,
                    onChanged: (v) => setState(() => _enabled = v),
                  ),
                  if (_isEditing) ...[
                    const SizedBox(height: Space.s),
                    Text(
                      'Changes apply to upcoming reminders. If you move today\'s time, '
                      'the new time is used from now on; records already made stay in History.',
                      style: theme.textTheme.bodySmall?.copyWith(color: mint.secondaryReadable),
                    ),
                  ],
                  const SizedBox(height: Space.xl),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                        : const Text('Save'),
                  ),
                  if (_isEditing) ...[
                    const SizedBox(height: Space.m),
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: mint.danger),
                      onPressed: _delete,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete reminder'),
                    ),
                  ],
                  const SizedBox(height: Space.xxl),
                ],
              ),
            ),
    );
  }
}
