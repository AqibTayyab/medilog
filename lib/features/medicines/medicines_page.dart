import 'package:flutter/material.dart';

import '../../app/bootstrap.dart';
import '../../app/theme.dart';
import '../../data/models/medicine.dart';
import '../../ui/shared/empty_state.dart';
import '../../ui/shared/medilog_logo.dart';
import 'medicine_editor_sheet.dart';
import 'medicines_view_model.dart';

enum _MedicineMenu { edit, archive, unarchive, delete }

/// Medicines tab: search, add, edit, archive, controlled permanent deletion.
class MedicinesPage extends StatelessWidget {
  const MedicinesPage({super.key, required this.vm, required this.deps});

  final MedicinesViewModel vm;
  final AppDependencies deps;

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _onMenu(BuildContext context, _MedicineMenu action, Medicine m) async {
    try {
      switch (action) {
        case _MedicineMenu.edit:
          await showMedicineEditor(context, deps: deps, medicine: m);
        case _MedicineMenu.archive:
          await vm.archive(m);
          if (context.mounted) {
            _snack(context, '${m.name} archived. Its reminders are off; history is kept.');
          }
        case _MedicineMenu.unarchive:
          await vm.unarchive(m);
          if (context.mounted) {
            _snack(context, '${m.name} restored. Switch its reminders on again in Reminders.');
          }
        case _MedicineMenu.delete:
          await _confirmDelete(context, m);
      }
    } catch (_) {
      if (context.mounted) _snack(context, 'That did not work (database error).');
    }
  }

  Future<void> _confirmDelete(BuildContext context, Medicine m) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: ctx.mint.danger),
        title: Text('Delete ${m.name} permanently?'),
        content: const Text(
          'This removes the medicine, all of its reminders and ALL of its dose '
          'history. It cannot be undone.\n\nIf you only want to stop reminders, '
          'archive it instead: history is kept.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: ctx.mint.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await vm.deletePermanently(m);
    if (context.mounted) _snack(context, '${m.name} deleted');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const MediLogTitle(subtitle: 'Medicines')),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: null,
          onPressed: () => showMedicineEditor(context, deps: deps),
          icon: const Icon(Icons.add),
          label: const Text('Add medicine'),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.s),
              child: TextField(
                onChanged: vm.setQuery,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search medicines',
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.l),
                child: FilterChip(
                  label: const Text('Show archived'),
                  selected: vm.showArchived,
                  selectedColor: context.mint.accentStrong,
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: vm.showArchived ? Colors.white : context.mint.textPrimary,
                  ),
                  onSelected: vm.setShowArchived,
                ),
              ),
            ),
            Expanded(child: _list(context)),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context) {
    if (vm.loading) return const Center(child: CircularProgressIndicator());
    if (vm.error != null) return ErrorState(message: vm.error!, onRetry: vm.load);
    if (vm.items.isEmpty) {
      final searching = vm.query.trim().isNotEmpty;
      return EmptyState(
        icon: searching ? Icons.search_off : Icons.medication_outlined,
        title: searching ? 'No matching medicines' : 'No medicines yet',
        message: searching ? null : 'Add a medicine, then give it one or more reminders.',
        actionLabel: searching ? null : 'Add medicine',
        onAction: searching ? null : () => showMedicineEditor(context, deps: deps),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, 96),
      itemCount: vm.items.length,
      separatorBuilder: (_, __) => const SizedBox(height: Space.m),
      itemBuilder: (context, i) => _tile(context, vm.items[i]),
    );
  }

  Widget _tile(BuildContext context, MedicineSummary s) {
    final theme = Theme.of(context);
    final mint = context.mint;
    final m = s.medicine;
    final reminders = s.reminderCount == 1 ? '1 reminder' : '${s.reminderCount} reminders';
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.xl, Space.m, Space.s, Space.m),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  if (m.doseText.isNotEmpty)
                    Text(m.doseText, style: theme.textTheme.bodyMedium?.copyWith(color: mint.secondaryReadable)),
                  if (m.notes.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.xs),
                      child: Text(
                        m.notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: mint.secondaryReadable),
                      ),
                    ),
                  const SizedBox(height: Space.s),
                  Row(
                    children: [
                      Icon(m.archived ? Icons.inventory_2_outlined : Icons.alarm, size: 18, color: mint.secondaryReadable),
                      const SizedBox(width: Space.xs),
                      Text(
                        m.archived ? 'Archived · $reminders' : reminders,
                        style: theme.textTheme.labelLarge?.copyWith(color: mint.secondaryReadable),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<_MedicineMenu>(
              tooltip: 'Actions for ${m.name}',
              onSelected: (a) => _onMenu(context, a, m),
              itemBuilder: (_) => [
                const PopupMenuItem(value: _MedicineMenu.edit, child: Text('Edit')),
                if (m.archived)
                  const PopupMenuItem(value: _MedicineMenu.unarchive, child: Text('Unarchive'))
                else
                  const PopupMenuItem(value: _MedicineMenu.archive, child: Text('Archive')),
                const PopupMenuItem(value: _MedicineMenu.delete, child: Text('Delete permanently…')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
