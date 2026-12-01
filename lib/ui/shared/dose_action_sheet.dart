import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../data/models/dose_log.dart';
import 'dose_status_line.dart';

enum DoseSheetAction { taken, skip, undo }

/// Bottom sheet opened from the status line: Taken / Skip / Undo.
/// Returns the chosen action; the caller performs it and reports the result.
Future<DoseSheetAction?> showDoseActionSheet(
  BuildContext context, {
  required DoseLog dose,
  required String title,
  required String subtitle,
  required int nowMs,
  required bool use24h,
}) {
  return showModalBottomSheet<DoseSheetAction>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final info = DoseStatusInfo.of(sheetContext, dose, nowMs, use24h: use24h);
      final theme = Theme.of(sheetContext);
      final pending = dose.status == DoseStatus.pending;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: Space.xs),
              Text(subtitle, style: theme.textTheme.bodyMedium?.copyWith(color: sheetContext.mint.secondaryReadable)),
              const SizedBox(height: Space.m),
              Row(
                children: [
                  Icon(info.icon, color: info.color),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Text(
                      info.text,
                      style: theme.textTheme.titleMedium?.copyWith(color: info.color),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xl),
              if (pending) ...[
                FilledButton.icon(
                  onPressed: () => Navigator.pop(sheetContext, DoseSheetAction.taken),
                  icon: const Icon(Icons.check),
                  label: const Text('Taken'),
                ),
                const SizedBox(height: Space.s),
                OutlinedButton.icon(
                  onPressed: () => Navigator.pop(sheetContext, DoseSheetAction.skip),
                  icon: const Icon(Icons.skip_next_outlined),
                  label: const Text('Skip this dose'),
                ),
              ] else
                OutlinedButton.icon(
                  onPressed: () => Navigator.pop(sheetContext, DoseSheetAction.undo),
                  icon: const Icon(Icons.undo),
                  label: const Text('Undo (clear this record)'),
                ),
              const SizedBox(height: Space.s),
              Text(
                'Records are self-reported. MediLog does not advise skipping or '
                'repeating a dose.',
                style: theme.textTheme.bodySmall?.copyWith(color: sheetContext.mint.secondaryReadable),
              ),
            ],
          ),
        ),
      );
    },
  );
}
