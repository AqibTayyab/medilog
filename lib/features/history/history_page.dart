import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/time_utils.dart';
import '../../data/models/dose_log.dart';
import '../../ui/shared/empty_state.dart';
import '../../ui/shared/medilog_logo.dart';
import 'history_view_model.dart';

/// History tab: passed occurrences with Taken / Skipped / Unconfirmed, filter
/// by date and medicine, and explicit correction (Undo).
/// "Unconfirmed" is NOT proof that a dose was missed.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key, required this.vm});

  final HistoryViewModel vm;

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: vm.date ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (picked != null) await vm.setDate(picked);
  }

  Future<void> _confirmUndo(BuildContext context, DoseLog dose) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Undo this record?'),
        content: Text(
          'This clears the ${dose.status == DoseStatus.taken ? 'taken' : 'skipped'} record for '
          '${dose.nameSnapshot}. It will show as unconfirmed. No new alert is sent.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Undo record')),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await vm.undo(dose.id);
    if (context.mounted && result.message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.message!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const MediLogTitle(subtitle: 'History')),
        body: Column(
          children: [
            _filters(context),
            Expanded(child: _content(context)),
          ],
        ),
      ),
    );
  }

  Widget _filters(BuildContext context) {
    final mint = context.mint;
    return SizedBox(
      height: 64,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
        children: [
          InputChip(
            avatar: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(vm.date == null ? 'Any date' : formatDateLong(vm.date!)),
            onPressed: () => _pickDate(context),
            onDeleted: vm.date == null ? null : () => vm.setDate(null),
            deleteButtonTooltipMessage: 'Clear date filter',
          ),
          const SizedBox(width: Space.s),
          PopupMenuButton<int>(
            tooltip: 'Filter by medicine',
            onSelected: (id) => vm.setMedicine(id == -1 ? null : id),
            itemBuilder: (_) => [
              const PopupMenuItem(value: -1, child: Text('All medicines')),
              for (final m in vm.medicines) PopupMenuItem(value: m.id, child: Text(m.name)),
            ],
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                child: Chip(
                  avatar: Icon(Icons.medication_outlined, size: 18, color: mint.secondaryReadable),
                  label: Text(vm.medicineFilterName ?? 'All medicines'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    if (vm.loading) return const Center(child: CircularProgressIndicator());
    if (vm.error != null) return ErrorState(message: vm.error!, onRetry: vm.load);
    if (vm.rows.isEmpty) {
      return const EmptyState(
        icon: Icons.history,
        title: 'Nothing here yet',
        message: 'Doses appear here once their scheduled time has passed.',
      );
    }

    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final items = <Object>[];
    String? lastDate;
    for (final d in vm.rows) {
      if (d.localDate != lastDate) {
        items.add(d.localDate);
        lastDate = d.localDate;
      }
      items.add(d);
    }
    if (vm.mayHaveMore) items.add(#more);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.xxl),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        if (item is String) return _header(context, item);
        if (item is DoseLog) return _row(context, item, use24h);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.m),
          child: OutlinedButton(onPressed: vm.showMore, child: const Text('Show older')),
        );
      },
    );
  }

  Widget _header(BuildContext context, String dateKey) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.l, bottom: Space.s),
      child: Semantics(
        header: true,
        child: Text(
          formatDateLong(parseLocalDateKey(dateKey)),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: context.mint.secondaryReadable,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, DoseLog d, bool use24h) {
    final theme = Theme.of(context);
    final mint = context.mint;
    final scheduled = formatInstant(d.scheduledAtUtc, use24h: use24h);

    final IconData icon;
    final String status;
    final Color color;
    switch (d.status) {
      case DoseStatus.taken:
        icon = Icons.check_circle_outline;
        status = 'Taken ${formatInstant(d.takenAtUtc ?? d.updatedAtUtc, use24h: use24h)}';
        color = mint.accentStrong;
      case DoseStatus.skipped:
        icon = Icons.skip_next_outlined;
        status = 'Skipped';
        color = mint.secondaryReadable;
      case DoseStatus.pending:
        icon = Icons.help_outline;
        status = 'Unconfirmed';
        color = mint.warning;
    }

    final title = d.doseSnapshot.isEmpty ? d.nameSnapshot : '${d.nameSnapshot} · ${d.doseSnapshot}';
    final undoable = d.status != DoseStatus.pending;

    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.s, Space.s),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      'Scheduled $scheduled · $status',
                      style: theme.textTheme.bodyMedium?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
              if (undoable)
                IconButton(
                  tooltip: 'Undo record',
                  onPressed: () => _confirmUndo(context, d),
                  icon: const Icon(Icons.undo),
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
