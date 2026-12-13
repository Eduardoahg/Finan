import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../cards/presentation/card_cycle_card.dart';
import '../../cards/presentation/card_plans_card.dart';
import '../../goals/presentation/goal_backing_notice.dart';
import '../../loans/presentation/guarantee_summary.dart';
import '../../savings/domain/savings_profile.dart';
import '../../savings/presentation/certificate_card.dart';
import '../../savings/presentation/savings_projection_card.dart';
import '../../savings/presentation/savings_yield_card.dart';
import '../../savings/providers.dart';
import '../../settings/providers.dart';
import '../../transactions/presentation/transaction_tile.dart';
import '../../transactions/providers.dart';
import '../domain/account.dart';
import '../providers.dart';
import 'account_labels.dart';
import 'account_visuals.dart';

enum _Action { edit, archive, delete }

class AccountDetailPage extends ConsumerWidget {
  const AccountDetailPage({super.key, required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider(accountId));
    return account.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => const Scaffold(body: Center(child: Text('No se pudo cargar la cuenta'))),
      data: (item) => item == null
          ? Scaffold(
              appBar: AppBar(),
              body: const Center(child: Text('La cuenta no existe')),
            )
          : _AccountDetail(item: item),
    );
  }
}

class _AccountDetail extends ConsumerWidget {
  const _AccountDetail({required this.item});

  final AccountWithBalance item;

  Future<void> _onAction(BuildContext context, WidgetRef ref, _Action action) async {
    final repo = ref.read(accountRepositoryProvider);
    final a = item.account;
    switch (action) {
      case _Action.edit:
        await context.push(Routes.editAccount(a.id));
      case _Action.archive:
        final result = await repo.setArchived(a.id, archived: !a.isArchived);
        if (!context.mounted) return;
        switch (result) {
          case Ok():
            showMessage(context, a.isArchived ? 'Cuenta restaurada' : 'Cuenta archivada');
          case Err(:final failure):
            handleFailure(context, failure);
        }
      case _Action.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('¿Eliminar cuenta?'),
            content: const Text(
              'Solo se pueden eliminar cuentas sin movimientos. Si tiene historial, archívala.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Eliminar'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        final result = await repo.delete(a.id);
        if (!context.mounted) return;
        switch (result) {
          case Ok():
            context.pop();
            showMessage(context, 'Cuenta eliminada');
          case Err(:final failure):
            final refusal = failure is ValidationFailure && failure.fieldErrors.length == 1
                ? context.l10n.accountDeleteRefusal(failure.fieldErrors.keys.single)
                : null;
            if (refusal != null) {
              showMessage(context, refusal);
            } else {
              handleFailure(context, failure);
            }
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = item.account;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final txs = ref.watch(transactionsProvider(accountId: a.id));
    final profile = a.type == AccountType.savings ? ref.watch(savingsProfileProvider(a.id)) : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(a.name),
        actions: [
          PopupMenuButton<_Action>(
            tooltip: 'Opciones',
            onSelected: (action) => _onAction(context, ref, action),
            itemBuilder: (_) => [
              const PopupMenuItem(value: _Action.edit, child: Text('Editar')),
              PopupMenuItem(
                value: _Action.archive,
                child: Text(a.isArchived ? 'Restaurar' : 'Archivar'),
              ),
              const PopupMenuItem(value: _Action.delete, child: Text('Eliminar')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            maxWidth: 820,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(Insets.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            TokenAvatar(
                              icon: accountTypeIcon(a.type),
                              color: colors.token(a.colorToken),
                            ),
                            const SizedBox(width: Insets.md),
                            Expanded(
                              child: Text(
                                [
                                  a.type.label,
                                  a.currencyCode,
                                  if (a.last4 != null) '•••• ${a.last4}',
                                ].join(' · '),
                                style: text.bodySmall,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Insets.lg),
                        Text(
                          a.isCreditCard ? 'Saldo (negativo = deuda)' : 'Saldo actual',
                          style: text.labelSmall,
                        ),
                        const SizedBox(height: Insets.xs),
                        AmountText(
                          item.balanceMinor,
                          a.currencyCode,
                          style: AppTextStyles.amountHero,
                          textAlign: TextAlign.start,
                        ),
                        if (a.isCreditCard) ...[
                          const SizedBox(height: Insets.lg),
                          Wrap(
                            spacing: Insets.xxl,
                            runSpacing: Insets.md,
                            children: [
                              if (a.creditLimitMinor != null)
                                _Metric(
                                  'Límite',
                                  AmountText(
                                    a.creditLimitMinor!,
                                    a.currencyCode,
                                    textAlign: TextAlign.start,
                                  ),
                                ),
                              if (item.availableCreditMinor != null)
                                _Metric(
                                  'Disponible',
                                  AmountText(
                                    item.availableCreditMinor!,
                                    a.currencyCode,
                                    textAlign: TextAlign.start,
                                  ),
                                ),
                              if (a.statementDay != null)
                                _Metric('Corte', Text('Día ${a.statementDay}')),
                              if (a.paymentDueDay != null)
                                _Metric(
                                  'Pago',
                                  Text(
                                    'Día ${a.paymentDueDay}',
                                    style: TextStyle(color: colors.warning),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: Insets.lg),
                        Wrap(
                          spacing: Insets.sm,
                          runSpacing: Insets.sm,
                          children: [
                            FilledButton.icon(
                              onPressed: () => context.push(Routes.newTransaction(accountId: a.id)),
                              icon: const Icon(Icons.add),
                              label: const Text('Movimiento'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (_) => _AdjustBalanceDialog(item: item),
                              ),
                              icon: const Icon(Icons.tune),
                              label: const Text('Ajustar saldo'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Spending money that backs goals is allowed; it is flagged.
                GoalBackingNotice(
                  accountId: a.id,
                  currencyCode: a.currencyCode,
                  padding: const EdgeInsets.only(top: Insets.md),
                ),
                if (a.isCreditCard) ...[
                  const SizedBox(height: Insets.lg),
                  CardCycleCard(account: a),
                  CardPlansCard(account: a),
                ],
                if (a.type == AccountType.savings)
                  GuaranteeSummary(
                    accountId: a.id,
                    currencyCode: a.currencyCode,
                    balanceMinor: item.balanceMinor,
                    padding: const EdgeInsets.only(top: Insets.md),
                  ),
                if (profile?.value case final p?) ...[
                  if (p.kind == SavingsKind.certificate) ...[
                    const SizedBox(height: Insets.lg),
                    CertificateCard(account: a, profile: p),
                  ],
                  const SizedBox(height: Insets.lg),
                  SavingsYieldCard(account: a, profile: p),
                  const SizedBox(height: Insets.lg),
                  SavingsProjectionCard(account: a),
                ] else if (profile != null && profile.hasValue) ...[
                  const SizedBox(height: Insets.md),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () => context.push(Routes.editAccount(a.id)),
                      icon: const Icon(Icons.savings_outlined),
                      label: Text(context.l10n.savingsAddYield),
                    ),
                  ),
                ],
                const SectionLabel('Movimientos'),
                txs.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(Insets.xl),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const Text('No se pudieron cargar los movimientos'),
                  data: (list) => list.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: Insets.xl),
                          child: Text(
                            'Sin movimientos en esta cuenta.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (var i = 0; i < list.length; i++) ...[
                                if (i > 0) const Divider(indent: 72),
                                TransactionTile(entry: list[i], perspectiveAccountId: a.id),
                              ],
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelSmall),
      const SizedBox(height: Insets.xs),
      value,
    ],
  );
}

/// Sets the real balance by recording an adjustment for the difference.
class _AdjustBalanceDialog extends ConsumerStatefulWidget {
  const _AdjustBalanceDialog({required this.item});
  final AccountWithBalance item;

  @override
  ConsumerState<_AdjustBalanceDialog> createState() => _AdjustBalanceDialogState();
}

class _AdjustBalanceDialogState extends ConsumerState<_AdjustBalanceDialog> {
  late final TextEditingController _target;
  final _rate = TextEditingController();
  Map<String, String> _errors = const {};

  @override
  void initState() {
    super.initState();
    final a = widget.item.account;
    _target = TextEditingController(
      text: const MoneyFormatter().toEditableText(widget.item.balanceMinor, a.currency),
    );
    _prefillRate();
  }

  Future<void> _prefillRate() async {
    final base = await ref.read(settingsRepositoryProvider).get();
    final code = widget.item.account.currencyCode;
    if (code == base.baseCurrency) return;
    final rate = await ref.read(transactionRepositoryProvider).latestRate(code, base.baseCurrency);
    if (mounted && rate != null && _rate.text.isEmpty) {
      setState(() => _rate.text = FxConverter.formatRate(rate));
    }
  }

  @override
  void dispose() {
    _target.dispose();
    _rate.dispose();
    super.dispose();
  }

  Future<void> _save(String baseCurrency) async {
    final a = widget.item.account;
    final parsed = MoneyParser.parse(_target.text, a.currency, allowNegative: true);
    if (!parsed.isOk) {
      setState(() => _errors = {'amount': parsed.message!});
      return;
    }
    int? rate;
    if (a.currencyCode != baseCurrency) {
      final r = FxConverter.parseRate(_rate.text);
      if (!r.isOk) {
        setState(() => _errors = {'fxRate': 'Indica una tasa válida'});
        return;
      }
      rate = r.value;
    }
    final result = await ref
        .read(transactionRepositoryProvider)
        .adjustBalance(
          accountId: a.id,
          currentBalanceMinor: widget.item.balanceMinor,
          targetMinor: parsed.value!,
          when: DateTime.now(),
          fxRateE8: rate,
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context);
        showMessage(context, 'Saldo ajustado');
      case Err(:final failure):
        setState(() => _errors = handleFailure(context, failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.item.account;
    final base = ref.watch(appSettingsProvider).value?.baseCurrency ?? a.currencyCode;
    return AlertDialog(
      title: const Text('Ajustar saldo'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Escribe el saldo real. Se registrará un ajuste por la diferencia; '
              'no cuenta como ingreso ni gasto.',
            ),
            formGap,
            AmountField(
              controller: _target,
              currency: a.currency,
              label: 'Saldo real',
              allowNegative: true,
              errorText: _errors['amount'],
            ),
            if (a.currencyCode != base) ...[
              formGap,
              TextField(
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Tasa ${a.currencyCode} → $base',
                  errorText: _errors['fxRate'],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: () => _save(base), child: const Text('Ajustar')),
      ],
    );
  }
}
