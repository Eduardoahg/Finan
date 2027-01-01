import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_order.dart';
import '../../accounts/providers.dart';
import '../../categories/providers.dart';
import '../../loans/domain/loan.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/presentation/transaction_title.dart';
import '../../transactions/providers.dart';
import '../domain/online_purchase.dart';
import '../domain/online_purchase_repository.dart';
import '../providers.dart';
import 'receive_expense_fields.dart';

enum _ProductMode { newExpense, linkExpense, linkPlan, none }

/// "Recibí el paquete": records the real parts (product, courier, taxes).
/// Pops `true` when the purchase was received.
class ReceivePurchaseSheet extends ConsumerStatefulWidget {
  const ReceivePurchaseSheet({super.key, required this.purchase});

  final OnlinePurchase purchase;

  @override
  ConsumerState<ReceivePurchaseSheet> createState() => _ReceivePurchaseSheetState();
}

class _ReceivePurchaseSheetState extends ConsumerState<ReceivePurchaseSheet> {
  late final DateTime _today = LocalDates.parse(LocalDates.format(ref.read(clockProvider).now()));
  late final _product = ReceiveExpenseInput(date: _today);
  late final _courier = ReceiveExpenseInput(date: _today);
  late final _taxes = ReceiveExpenseInput(date: _today);
  _ProductMode _mode = _ProductMode.newExpense;
  String? _expenseId;
  String? _planId;
  bool _withCourier = false;
  bool _withTaxes = false;
  Map<String, String> _errors = const {};
  bool _saving = false;

  @override
  void dispose() {
    _product.dispose();
    _courier.dispose();
    _taxes.dispose();
    super.dispose();
  }

  String _modeLabel(AppLocalizations l10n, _ProductMode m) => switch (m) {
    _ProductMode.newExpense => l10n.receiveProductNew,
    _ProductMode.linkExpense => l10n.receiveProductLink,
    _ProductMode.linkPlan => l10n.receiveProductPlan,
    _ProductMode.none => l10n.receiveProductNone,
  };

  /// Gives every input an account that exists in [accounts] (one in the base
  /// currency first).
  void _defaultAccounts(List<Account> accounts, String base) {
    if (accounts.isEmpty) return;
    final fallback = accounts.firstWhere(
      (a) => a.currencyCode == base,
      orElse: () => accounts.first,
    );
    for (final input in [_product, _courier, _taxes]) {
      if (!accounts.any((a) => a.id == input.accountId)) input.accountId = fallback.id;
    }
  }

  Future<void> _save(List<Account> accounts) async {
    final l10n = context.l10n;
    final errors = <String, String>{};
    ProductSource? product;
    switch (_mode) {
      case _ProductMode.newExpense:
        product = _product.toExpense(l10n, accounts, errors, 'product');
      case _ProductMode.linkExpense:
        if (_expenseId == null) {
          errors['product'] = l10n.receivePickRequired;
        } else {
          product = LinkExpense(_expenseId!);
        }
      case _ProductMode.linkPlan:
        if (_planId == null) {
          errors['product'] = l10n.receivePickRequired;
        } else {
          product = LinkCardPlan(_planId!);
        }
      case _ProductMode.none:
        break;
    }
    final courier = _withCourier ? _courier.toExpense(l10n, accounts, errors, 'courier') : null;
    final taxes = _withTaxes ? _taxes.toExpense(l10n, accounts, errors, 'taxes') : null;
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final result = await ref
        .read(onlinePurchaseRepositoryProvider)
        .receive(
          widget.purchase.id,
          d: ReceiveDraft(
            product: product,
            courier: courier is NewExpense ? courier : null,
            taxes: taxes is NewExpense ? taxes : null,
          ),
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context, true);
      case Err(:final failure):
        setState(() => _saving = false);
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final base = widget.purchase.baseCurrency;
    final accounts = [
      for (final a in ref.watch(accountsProvider()).value ?? const <AccountWithBalance>[])
        a.account,
    ];
    final recent = ref.watch(recentAccountIdsProvider);
    if (recent.hasValue || recent.hasError) {
      _defaultAccounts(accounts.byRecentUse(recent.value ?? const []), base);
    }
    void refresh() => setState(() {});

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Insets.lg,
        Insets.md,
        Insets.lg,
        Insets.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.receiveTitle, style: text.titleLarge),
          const SizedBox(height: Insets.xs),
          Text(l10n.receiveSubtitle, style: text.bodyMedium),
          const SizedBox(height: Insets.lg),
          DropdownButtonFormField<_ProductMode>(
            key: const ValueKey('receive-product-mode'),
            isExpanded: true,
            initialValue: _mode,
            decoration: InputDecoration(
              labelText: l10n.receiveProduct,
              errorText: _errors['product'],
            ),
            items: [
              for (final m in _ProductMode.values)
                DropdownMenuItem(value: m, child: Text(_modeLabel(l10n, m))),
            ],
            onChanged: (m) => setState(() => _mode = m ?? _mode),
          ),
          formGap,
          switch (_mode) {
            _ProductMode.newExpense => ReceiveExpenseFields(
              keyPrefix: 'product',
              input: _product,
              accounts: accounts,
              baseCurrency: base,
              errors: _errors,
              onChanged: refresh,
            ),
            _ProductMode.linkExpense => _ExpensePicker(
              selectedId: _expenseId,
              onChanged: (id) => setState(() => _expenseId = id),
            ),
            _ProductMode.linkPlan => _PlanPicker(
              selectedId: _planId,
              onChanged: (id) => setState(() => _planId = id),
            ),
            _ProductMode.none => const SizedBox.shrink(),
          },
          SwitchListTile(
            key: const ValueKey('receive-courier-switch'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.receiveCourierSwitch),
            value: _withCourier,
            onChanged: (v) => setState(() => _withCourier = v),
          ),
          if (_withCourier)
            ReceiveExpenseFields(
              keyPrefix: 'courier',
              input: _courier,
              accounts: accounts,
              baseCurrency: base,
              errors: _errors,
              onChanged: refresh,
            ),
          SwitchListTile(
            key: const ValueKey('receive-taxes-switch'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.receiveTaxesSwitch),
            value: _withTaxes,
            onChanged: (v) => setState(() => _withTaxes = v),
          ),
          if (_withTaxes)
            ReceiveExpenseFields(
              keyPrefix: 'taxes',
              input: _taxes,
              accounts: accounts,
              baseCurrency: base,
              errors: _errors,
              onChanged: refresh,
            ),
          const SizedBox(height: Insets.lg),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: Insets.sm,
            children: [
              TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: Text(l10n.calcNameCancel),
              ),
              FilledButton(
                onPressed: _saving ? null : () => _save(accounts),
                child: Text(l10n.receiveSave),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Transaction ids and plan ids already linked to a purchase.
({Set<String> transactions, Set<String> plans}) _linked(List<OnlinePurchase> purchases) => (
  transactions: {
    for (final p in purchases)
      for (final part in p.parts) part.transactionId,
  },
  plans: {
    for (final p in purchases)
      if (p.productLoanId != null) p.productLoanId!,
  },
);

class _ExpensePicker extends ConsumerWidget {
  const _ExpensePicker({required this.selectedId, required this.onChanged});

  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final linked = _linked(ref.watch(onlinePurchasesProvider).value ?? const []).transactions;
    final expenses = [
      for (final t in ref.watch(transactionsProvider).value ?? const <TransactionEntry>[])
        if (t.kind == TransactionKind.expense && t.loanId == null && !linked.contains(t.id)) t,
    ];
    if (expenses.isEmpty) return Text(l10n.receiveNoExpenses);
    final categories = ref.watch(categoriesByIdProvider);
    // Without a description many expenses share a name: the date tells them
    // apart.
    String nameOf(TransactionEntry t) => t.description.isNotEmpty
        ? t.description
        : '${l10n.transactionTitle(t, categoryName: categories[t.categoryId]?.name)}'
              ' · ${LocalDates.short(t.occurredAt)}';
    return DropdownButtonFormField<String>(
      key: const ValueKey('receive-product-expense'),
      isExpanded: true,
      initialValue: expenses.any((t) => t.id == selectedId) ? selectedId : null,
      decoration: InputDecoration(labelText: l10n.receiveExpense),
      items: [
        for (final t in expenses)
          DropdownMenuItem(
            value: t.id,
            child: Row(
              children: [
                Expanded(child: Text(nameOf(t), overflow: TextOverflow.ellipsis)),
                const SizedBox(width: Insets.sm),
                AmountText(t.amountMinor, t.currencyCode),
              ],
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class _PlanPicker extends ConsumerWidget {
  const _PlanPicker({required this.selectedId, required this.onChanged});

  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final linked = _linked(ref.watch(onlinePurchasesProvider).value ?? const []).plans;
    final plans = [
      for (final l in ref.watch(installmentPlansProvider).value ?? const <Loan>[])
        if (!linked.contains(l.id)) l,
    ];
    if (plans.isEmpty) return Text(l10n.receiveNoPlans);
    return DropdownButtonFormField<String>(
      key: const ValueKey('receive-product-plan'),
      isExpanded: true,
      initialValue: plans.any((l) => l.id == selectedId) ? selectedId : null,
      decoration: InputDecoration(labelText: l10n.receivePlan),
      items: [
        for (final l in plans)
          DropdownMenuItem(
            value: l.id,
            child: Row(
              children: [
                Expanded(child: Text(l.name, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: Insets.sm),
                AmountText(l.principalMinor, l.currencyCode),
              ],
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
