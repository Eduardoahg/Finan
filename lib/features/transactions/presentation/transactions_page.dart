import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/shell.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../accounts/providers.dart';
import '../../settings/providers.dart';
import '../domain/transaction_entry.dart';
import '../providers.dart';
import 'transaction_detail_panel.dart';
import 'transaction_filter_sheet.dart';
import 'transaction_shortcuts.dart';
import 'transaction_tile.dart';
import 'transactions_table.dart';

class TransactionsPage extends ConsumerStatefulWidget {
  const TransactionsPage({super.key});

  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  late final _search = TextEditingController(text: ref.read(activeTransactionFilterProvider).text);
  String? _selectedId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _delete(TransactionEntry e) async {
    final repo = ref.read(transactionRepositoryProvider);
    final result = await repo.delete(e.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        if (_selectedId == e.id) setState(() => _selectedId = null);
        showMessage(
          context,
          'Movimiento eliminado',
          action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.restore(e.id)),
        );
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < Breakpoints.medium;
    final table = width >= Breakpoints.expanded;
    final split = width >= 1280;
    final filter = ref.watch(activeTransactionFilterProvider);
    final txs = ref.watch(filteredTransactionsProvider);
    final hasAccounts = ref.watch(accountsProvider()).value?.isNotEmpty ?? true;
    final now = ref.watch(clockProvider).now();
    final filtering = filter.activeCount > 0 || filter.text.trim().isNotEmpty;

    void newTransaction() => context.push(Routes.newTransaction());

    final searchRow = Row(
      children: [
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: ref.read(activeTransactionFilterProvider.notifier).setText,
            decoration: InputDecoration(
              hintText: 'Buscar por descripción, cuenta, categoría o etiqueta',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: filter.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpiar búsqueda',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _search.clear();
                        ref.read(activeTransactionFilterProvider.notifier).setText('');
                      },
                    ),
            ),
          ),
        ),
        const SizedBox(width: Insets.sm),
        Badge(
          isLabelVisible: filter.activeCount > 0,
          label: Text('${filter.activeCount}'),
          child: IconButton.outlined(
            tooltip: 'Filtros',
            icon: const Icon(Icons.filter_list),
            onPressed: () => showTransactionFilters(context),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Movimientos'),
        actions: [
          if (compact) const PrivacyToggleButton(),
          if (!compact && hasAccounts)
            Padding(
              padding: const EdgeInsets.only(right: Insets.lg, left: Insets.sm),
              child: FilledButton.icon(
                onPressed: newTransaction,
                icon: const Icon(Icons.add),
                label: const Text('Nuevo movimiento'),
              ),
            ),
        ],
      ),
      floatingActionButton: compact && hasAccounts
          ? FloatingActionButton.extended(
              onPressed: newTransaction,
              icon: const Icon(Icons.add),
              label: const Text('Nuevo'),
            )
          : null,
      body: !hasAccounts
          ? EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Primero crea una cuenta',
              message:
                  'Los movimientos siempre pertenecen a una cuenta: efectivo, banco o tarjeta.',
              actionLabel: 'Crear cuenta',
              onAction: () => context.push(Routes.newAccount),
            )
          : txs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const EmptyState(
                icon: Icons.error_outline,
                title: 'No se pudieron cargar los movimientos',
                message: 'Cierra y vuelve a abrir la app.',
              ),
              data: (visible) {
                final empty = visible.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.only(top: Insets.xxl),
                        child: filtering
                            ? const EmptyState(
                                icon: Icons.search_off,
                                title: 'Sin resultados',
                                message: 'Prueba con otra palabra o quita algún filtro.',
                              )
                            : const EmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: 'Sin movimientos todavía',
                                message: 'Registra tu primer ingreso, gasto o transferencia.',
                              ),
                      )
                    : null;
                final header = [
                  if (!table) ...[const MonthSummaryCard(), const SizedBox(height: Insets.lg)],
                  searchRow,
                  const TransactionShortcuts(),
                  const ActiveFilterChips(),
                  if (filtering && visible.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Insets.sm),
                      child: Text(
                        visible.length == 1 ? '1 movimiento' : '${visible.length} movimientos',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ];

                if (table) {
                  final selected = visible.where((e) => e.id == _selectedId).firstOrNull;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl),
                    children: [
                      ...header,
                      const SizedBox(height: Insets.lg),
                      if (empty != null)
                        empty
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TransactionsTable(
                                entries: visible,
                                selectedId: selected?.id,
                                onSelect: (e) => split
                                    ? setState(() => _selectedId = e.id)
                                    : context.push(Routes.editTransaction(e.id)),
                              ),
                            ),
                            if (split && selected != null) ...[
                              const SizedBox(width: Insets.lg),
                              SizedBox(
                                width: 360,
                                child: TransactionDetailPanel(
                                  entry: selected,
                                  onDelete: () => _delete(selected),
                                  onClose: () => setState(() => _selectedId = null),
                                ),
                              ),
                            ],
                          ],
                        ),
                    ],
                  );
                }

                final groups = <String, List<TransactionEntry>>{};
                for (final e in visible) {
                  groups.putIfAbsent(LocalDates.format(e.occurredAt), () => []).add(e);
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, 96),
                  children: [
                    ConstrainedContent(
                      maxWidth: 820,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...header,
                          ?empty,
                          for (final entry in groups.entries) ...[
                            SectionLabel(LocalDates.relative(LocalDates.parse(entry.key), now)),
                            Card(
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  for (var i = 0; i < entry.value.length; i++) ...[
                                    if (i > 0) const Divider(indent: 72),
                                    Dismissible(
                                      key: ValueKey(entry.value[i].id),
                                      // Loan and goal movements are deleted
                                      // from the loan or the goal only.
                                      direction:
                                          entry.value[i].loanId != null ||
                                              entry.value[i].goalId != null
                                          ? DismissDirection.none
                                          : DismissDirection.endToStart,
                                      background: Container(
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.only(right: Insets.xl),
                                        color: context.finanColors.expense.withValues(alpha: 0.12),
                                        child: Icon(
                                          Icons.delete_outline,
                                          color: context.finanColors.expense,
                                        ),
                                      ),
                                      onDismissed: (_) => _delete(entry.value[i]),
                                      child: TransactionTile(entry: entry.value[i]),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

/// Income and expense of the current month in base currency.
/// Transfers and adjustments are excluded by design.
class MonthSummaryCard extends ConsumerWidget {
  const MonthSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(currentMonthTotalsProvider).value;
    final base = ref.watch(appSettingsProvider).value?.baseCurrency;
    final now = ref.watch(clockProvider).now();
    final text = Theme.of(context).textTheme;
    final colors = context.finanColors;
    if (totals == null || base == null) return const SizedBox(height: 120);

    final net = totals.incomeBaseMinor - totals.expenseBaseMinor;
    Widget metric(String label, Widget value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.labelSmall),
        const SizedBox(height: Insets.xs),
        value,
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              LocalDates.monthYear(now),
              style: text.titleSmall?.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: Insets.sm),
            AmountText(
              net,
              base,
              tone: AmountTone.signed,
              style: AppTextStyles.amountLarge,
              textAlign: TextAlign.start,
            ),
            Text('Balance del mes', style: text.bodySmall),
            const SizedBox(height: Insets.lg),
            Row(
              children: [
                Expanded(
                  child: metric(
                    'Ingresos',
                    AmountText(
                      totals.incomeBaseMinor,
                      base,
                      tone: AmountTone.income,
                      textAlign: TextAlign.start,
                    ),
                  ),
                ),
                Expanded(
                  child: metric(
                    'Gastos',
                    AmountText(
                      totals.expenseBaseMinor,
                      base,
                      tone: AmountTone.expense,
                      textAlign: TextAlign.start,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
