import 'package:flutter/material.dart';

import '../../app/bootstrap.dart';
import '../../app/theme.dart';
import '../../application/reminder_coordinator.dart';
import '../../core/validation.dart';
import '../../data/models/medicine.dart';

/// Bottom sheet to add or edit a medicine. Returns true when saved.
Future<bool?> showMedicineEditor(
  BuildContext context, {
  required AppDependencies deps,
  Medicine? medicine,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _MedicineEditor(deps: deps, medicine: medicine),
  );
}

class _MedicineEditor extends StatefulWidget {
  const _MedicineEditor({required this.deps, this.medicine});

  final AppDependencies deps;
  final Medicine? medicine;

  @override
  State<_MedicineEditor> createState() => _MedicineEditorState();
}

class _MedicineEditorState extends State<_MedicineEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _dose;
  late final TextEditingController _notes;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final m = widget.medicine;
    _name = TextEditingController(text: m?.name ?? '');
    _dose = TextEditingController(text: m?.doseText ?? '');
    _notes = TextEditingController(text: m?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = MedicineInput(name: _name.text, doseText: _dose.text, notes: _notes.text);
    final coordinator = widget.deps.reminderCoordinator;
    try {
      if (widget.medicine == null) {
        await coordinator.createMedicine(input);
      } else {
        await coordinator.updateMedicine(widget.medicine!.id, input);
      }
      widget.deps.refresh.bump();
      if (mounted) Navigator.of(context).pop(true);
    } on ValidationException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not save (database error). Nothing was changed.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.medicine != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(isEdit ? 'Edit medicine' : 'Add medicine', style: theme.textTheme.titleLarge),
              const SizedBox(height: Space.l),
              TextFormField(
                controller: _name,
                autofocus: !isEdit,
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
                  helperText: 'Your own words. MediLog gives no dosing advice.',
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
              if (_error != null) ...[
                const SizedBox(height: Space.s),
                Text(_error!, style: TextStyle(color: context.mint.danger)),
              ],
              const SizedBox(height: Space.l),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
