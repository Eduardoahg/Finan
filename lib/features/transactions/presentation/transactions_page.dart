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
import '../../categories/providers.dart';
import '../../settings/providers.dart';
import '../domain/transaction_entry.dart';
import '../providers.dart';
import 'transaction_tile.dart';

class TransactionsPage extends ConsumerStatefulWidget {
  const TransactionsPage({super.key});

  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(
    TransactionEntry e,
    Map<String, String> accountNames,
    Map<String, String> categoryNames,
  ) {
    if (_query.isEmpty) return true;
    final haystack = [
      e.description,
      e.note ?? '',
      e.counterpartyName ?? '',
      accountNames[e.accountId] ?? '',
      accountNames[e.toAccountId] ?? '',
      categoryNames[e.categoryId] ?? '',
      ...e.tags,
    ].join(' ').toLowerCase();
    return haystack.contains(_query);
  }

  Future<void> _delete(TransactionEntry e) async {
    final repo = ref.read(transactionRepositoryProvider);
    final result = await repo.delete(e.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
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
    final compact = MediaQuery.sizeOf(context).width < Breakpoints.medium;
    final txs = ref.watch(transactionsProvider());
    final accounts = ref.watch(accountsByIdProvider);
    final categories = ref.watch(categoriesByIdProvider);
    final hasAccounts = ref.watch(accountsProvider()).value?.isNotEmpty ?? true;
    final now = ref.watch(clockProvider).now();

    void newTransaction() => context.push(Routes.newTransaction());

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
              data: (all) {
                final accountNames = {for (final a in accounts.values) a.id: a.name};
                final categoryNames = {for (final c in categories.values) c.id: c.name};
                final visible = all.where((e) => _matches(e, accountNames, categoryNames)).toList();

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
                          const _MonthSummary(),
                          const SizedBox(height: Insets.lg),
                          TextField(
                            controller: _search,
                            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                            decoration: InputDecoration(
                              hintText: 'Buscar por descripción, cuenta, categoría o etiqueta',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: _query.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Limpiar',
                                      icon: const Icon(Icons.close),
                                      onPressed: () => setState(() {
                                        _search.clear();
                                        _query = '';
                                      }),
                                    ),
                            ),
                          ),
                          if (all.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: Insets.xxl),
                              child: EmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: 'Sin movimientos todavía',
                                message: 'Registra tu primer ingreso, gasto o transferencia.',
                              ),
                            )
                          else if (visible.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: Insets.xxl),
                              child: EmptyState(
                                icon: Icons.search_off,
                                title: 'Sin resultados',
                                message: 'Prueba con otra palabra.',
                              ),
                            ),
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
                                      direction: DismissDirection.endToStart,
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
class _MonthSummary extends ConsumerWidget {
  const _MonthSummary();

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
