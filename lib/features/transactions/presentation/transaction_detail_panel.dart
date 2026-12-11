import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/providers.dart';
import '../../income_sources/providers.dart';
import '../../settings/providers.dart';
import '../domain/transaction_entry.dart';

/// Read-only detail of a transaction for the desktop list/detail layout.
class TransactionDetailPanel extends ConsumerWidget {
  const TransactionDetailPanel({
    super.key,
    required this.entry,
    required this.onDelete,
    required this.onClose,
  });

  final TransactionEntry entry;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = entry;
    final text = Theme.of(context).textTheme;
    final accounts = ref.watch(accountsByIdProvider);
    final categories = ref.watch(categoriesByIdProvider);
    final sources = ref.watch(incomeSourcesByIdProvider);
    final base = ref.watch(appSettingsProvider).value?.baseCurrency;
    final category = e.categoryId == null ? null : categories[e.categoryId];
    final owned = e.loanId != null || e.goalId != null;

    final tone = switch (e.kind) {
      TransactionKind.income => AmountTone.income,
      TransactionKind.expense => AmountTone.expense,
      TransactionKind.transfer => AmountTone.transfer,
      TransactionKind.adjustment => AmountTone.signed,
    };

    Widget row(String label, Widget value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: text.labelSmall)),
          Expanded(child: value),
        ],
      ),
    );
    Widget plain(String value) => Text(value, style: text.bodyMedium);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text(e.kind.label, style: text.labelSmall)),
                IconButton(tooltip: 'Cerrar', icon: const Icon(Icons.close), onPressed: onClose),
              ],
            ),
            Text(e.description.isEmpty ? e.kind.label : e.description, style: text.titleMedium),
            const SizedBox(height: Insets.sm),
            AmountText(
              e.kind == TransactionKind.expense ? -e.amountMinor : e.amountMinor,
              e.currencyCode,
              tone: tone,
              style: AppTextStyles.amountLarge,
              textAlign: TextAlign.start,
            ),
            const Divider(height: Insets.xl),
            row('Fecha', plain(LocalDates.short(e.occurredAt))),
            row('Cuenta', plain(accounts[e.accountId]?.name ?? '—')),
            if (e.toAccountId != null) row('Destino', plain(accounts[e.toAccountId]?.name ?? '—')),
            if (e.toAmountMinor != null && e.toCurrencyCode != e.currencyCode)
              row(
                'Recibido',
                AmountText(e.toAmountMinor!, e.toCurrencyCode!, textAlign: TextAlign.start),
              ),
            if (category != null) row('Categoría', plain(categoryPath(category, categories))),
            if (e.incomeSourceId != null)
              row('Fuente', plain(sources[e.incomeSourceId]?.name ?? '—')),
            if (e.counterpartyName != null) row('Contraparte', plain(e.counterpartyName!)),
            if (e.paymentMethod != null) row('Método', plain(e.paymentMethod!.label)),
            if (e.tags.isNotEmpty) row('Etiquetas', plain(e.tags.map((t) => '#$t').join(' '))),
            if (base != null && base != e.currencyCode) ...[
              row(
                'Tasa',
                plain('1 ${e.currencyCode} = ${FxConverter.formatRate(e.fxRateE8)} $base'),
              ),
              row('En $base', AmountText(e.baseAmountMinor, base, textAlign: TextAlign.start)),
            ],
            if (e.status == TransactionStatus.pending) row('Estado', plain('Pendiente')),
            if ((e.note ?? '').isNotEmpty) row('Nota', plain(e.note!)),
            const SizedBox(height: Insets.lg),
            // Loan and goal movements are changed from the loan or the goal
            // only (R10).
            if (owned)
              Row(
                children: [
                  const Icon(Icons.info_outline),
                  const SizedBox(width: Insets.sm),
                  Expanded(
                    child: Text(
                      e.loanId != null
                          ? context.l10n.transactionLoanOwned
                          : context.l10n.transactionGoalOwned,
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => context.push(Routes.editTransaction(e.id)),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Editar'),
                    ),
                  ),
                  const SizedBox(width: Insets.sm),
                  OutlinedButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Eliminar'),
                  ),
                ],
              ),
            if (e.recurringRuleId == null && !owned && e.kind != TransactionKind.adjustment) ...[
              const SizedBox(height: Insets.sm),
              TextButton.icon(
                onPressed: () => context.push(Routes.recurringFromTransaction(e.id)),
                icon: const Icon(Icons.event_repeat_outlined),
                label: Text(context.l10n.recurringMakeRecurring),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
