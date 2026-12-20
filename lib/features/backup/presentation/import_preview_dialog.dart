import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../domain/backup_models.dart';

/// Snackbar text after an import, naming the replaced local loan rows (R32).
String importResultMessage(AppLocalizations l10n, ImportSummary s) {
  final base = l10n.backupImported(s.inserted, s.updated);
  if (s.replacedLoans.isEmpty) return base;
  return '$base · ${l10n.backupImportedLoansReplaced(s.replacedLoans.length, s.replacedLoanPayments, s.replacedLoanTransactions)}';
}

/// What a JSON import would change, shown before confirming. Pops `true`
/// to import.
class ImportPreviewDialog extends StatelessWidget {
  const ImportPreviewDialog({super.key, required this.summary});
  final ImportSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final rows = summary.tables.entries.where((e) => e.value.total > 0).toList();
    return AlertDialog(
      title: Text(l10n.backupPreviewTitle),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              summary.mode == ImportMode.restore
                  ? l10n.backupPreviewRestore
                  : l10n.backupPreviewMerge,
              style: text.bodyMedium,
            ),
            if (summary.replacedLoans.isNotEmpty) ...[
              const SizedBox(height: Insets.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_outlined, color: context.finanColors.warning),
                  const SizedBox(width: Insets.sm),
                  Expanded(
                    child: Text(
                      l10n.backupImportLoansReplaced(
                        summary.replacedLoans.length,
                        summary.replacedLoanPayments,
                        summary.replacedLoanTransactions,
                      ),
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: Insets.lg),
            for (final e in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Insets.xs),
                child: Row(
                  children: [
                    Expanded(child: Text(kBackupTableLabels[e.key] ?? e.key)),
                    const SizedBox(width: Insets.sm),
                    // On a phone the counts wrap instead of overflowing.
                    Flexible(
                      child: Text(
                        l10n.backupPreviewCounts(
                          e.value.inserted,
                          e.value.updated,
                          e.value.skipped,
                        ),
                        textAlign: TextAlign.end,
                        style: text.bodySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.backupPreviewCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.backupPreviewConfirm),
        ),
      ],
    );
  }
}
