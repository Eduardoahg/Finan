import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers.dart';
import '../../loans/presentation/guarantee_shortfall.dart';
import '../../savings/domain/savings_profile.dart';
import '../../savings/domain/withdrawal_lock.dart';
import '../../savings/presentation/withdrawal_lock.dart';
import '../../savings/providers.dart';
import '../../settings/providers.dart';
import '../../transactions/providers.dart';
import '../domain/goal.dart';
import '../providers.dart';
import 'goal_labels.dart';

/// Opens the sheet for [action]: a bottom sheet on phones, a dialog
/// elsewhere. Shows a confirmation when it saved.
Future<void> showGoalMoneySheet(BuildContext context, Goal goal, GoalMoneyAction action) async {
  final sheet = GoalMoneySheet(goal: goal, action: action);
  final bool? saved;
  if (MediaQuery.sizeOf(context).width < Breakpoints.medium) {
    saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => sheet,
    );
  } else {
    saved = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: sheet),
      ),
    );
  }
  if (saved == true && context.mounted) showMessage(context, context.l10n.goalMoneySaved);
}

/// Aportar / retirar (a linked transfer with another account, cross-currency
/// like the transfer form) or asignar / liberar (no transaction).
class GoalMoneySheet extends ConsumerStatefulWidget {
  const GoalMoneySheet({super.key, required this.goal, required this.action});

  final Goal goal;
  final GoalMoneyAction action;

  @override
  ConsumerState<GoalMoneySheet> createState() => _GoalMoneySheetState();
}

class _GoalMoneySheetState extends ConsumerState<GoalMoneySheet> {
  final _amount = TextEditingController();
  final _toAmount = TextEditingController();
  final _rate = TextEditingController();
  String? _otherId;

  /// Source currency the rate field was last prefilled for.
  String? _rateFor;
  late DateTime _date;
  Map<String, String> _errors = const {};
  bool _saving = false;

  bool get _isTransfer =>
      widget.action == GoalMoneyAction.deposit || widget.action == GoalMoneyAction.withdraw;

  DateTime get _startOn => LocalDates.parse(widget.goal.startOn);

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider).now();
    final today = DateTime(now.year, now.month, now.day);
    // Nothing can be dated before the goal's start.
    _date = today.isBefore(_startOn) ? _startOn : today;
    switch (widget.action) {
      case GoalMoneyAction.withdraw:
        _startPrefill(widget.goal.currencyCode);
      case GoalMoneyAction.deposit:
        // The first other account is preselected once the list loads.
        ref.listenManual(accountsProvider(), (_, next) {
          if (_otherId != null) return;
          for (final a in next.value ?? const <AccountWithBalance>[]) {
            if (a.account.id == widget.goal.accountId) continue;
            _otherId = a.account.id;
            _startPrefill(a.account.currencyCode);
            return;
          }
        }, fireImmediately: true);
      case GoalMoneyAction.assign || GoalMoneyAction.release:
        break;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _toAmount.dispose();
    _rate.dispose();
    super.dispose();
  }

  /// Currency the money leaves from: the other account on a deposit, the
  /// goal's on a withdrawal.
  String _sourceCurrency(Account? other) =>
      widget.action == GoalMoneyAction.deposit && other != null
      ? other.currencyCode
      : widget.goal.currencyCode;

  /// Suggests the last known [source] → base rate, like the transfer form.
  /// A result that arrives after the user picked another source currency
  /// is dropped.
  Future<void> _startPrefill(String source) async {
    _rateFor = source;
    final base = (await ref.read(settingsRepositoryProvider).get()).baseCurrency;
    if (source == base) return;
    final rate = await ref.read(transactionRepositoryProvider).latestRate(source, base);
    if (!mounted || _rateFor != source || rate == null || _rate.text.isNotEmpty) return;
    setState(() => _rate.text = FxConverter.formatRate(rate));
  }

  Future<void> _save({required Account? other, required String base}) async {
    final l10n = context.l10n;
    final action = widget.action;
    final goal = widget.goal;
    final errors = <String, String>{};

    final amountCurrency = Currency.of(_sourceCurrency(other));
    final amount = MoneyParser.parse(_amount.text, amountCurrency);
    if (!amount.isOk) {
      errors['amount'] = amount.message!;
    } else if (amount.value! <= 0) {
      errors['amount'] = l10n.goalErrorAmountPositive;
    }

    final cross = _isTransfer && other != null && other.currencyCode != goal.currencyCode;
    int? toAmount;
    if (_isTransfer && other == null) errors['account'] = l10n.goalErrorOtherAccount;
    if (cross) {
      final arriving = action == GoalMoneyAction.deposit
          ? Currency.of(goal.currencyCode)
          : other.currency;
      final parsed = MoneyParser.parse(_toAmount.text, arriving);
      if (_toAmount.text.trim().isEmpty) {
        errors['toAmount'] = l10n.goalErrorToAmount;
      } else if (!parsed.isOk || parsed.value! <= 0) {
        errors['toAmount'] = parsed.message ?? l10n.goalErrorAmountPositive;
      } else {
        toAmount = parsed.value;
      }
    }

    int? rate;
    if (_isTransfer && _sourceCurrency(other) != base && _rate.text.trim().isNotEmpty) {
      final parsed = FxConverter.parseRate(_rate.text);
      parsed.isOk ? rate = parsed.value : errors['fxRate'] = l10n.goalErrorRate;
    }

    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    // Money leaving a locked savings account: warn, do not block.
    if (_isTransfer) {
      final source = action == GoalMoneyAction.deposit ? other! : null;
      final sourceId = source?.id ?? goal.accountId;
      // Wait for the profile when it is still loading, so the warning is
      // never skipped. A failed read means no known lock; the warning is
      // advisory only, so the transfer goes on without it.
      SavingsProfile? profile;
      try {
        profile = await ref.read(savingsProfileProvider(sourceId).future);
      } on Object catch (error, stack) {
        AppLogger.error('Savings profile read failed before a goal transfer', error, stack);
        profile = null;
      }
      if (!mounted) return;
      final reason = WithdrawalLock.reason(profile, LocalDates.format(_date));
      final shortfall = await guaranteeShortfall(
        ref,
        accountId: sourceId,
        withdrawMinor: amount.value!,
      );
      if (!mounted) return;
      if ((reason != null || shortfall != null) &&
          !await confirmLockedWithdrawal(
            context,
            lock: reason,
            guaranteeShortfallMinor: shortfall,
            currencyCode: source?.currencyCode ?? goal.currencyCode,
          )) {
        return;
      }
      if (!mounted) return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });

    final repo = ref.read(goalRepositoryProvider);
    final on = LocalDates.format(_date);
    final value = amount.value!;
    final result = switch (action) {
      GoalMoneyAction.deposit => await repo.deposit(
        goal.id,
        fromAccountId: other!.id,
        amountMinor: value,
        toAmountMinor: toAmount,
        occurredOn: on,
        fxRateE8: rate,
      ),
      GoalMoneyAction.withdraw => await repo.withdraw(
        goal.id,
        toAccountId: other!.id,
        amountMinor: value,
        toAmountMinor: toAmount,
        occurredOn: on,
        fxRateE8: rate,
      ),
      GoalMoneyAction.assign => await repo.assign(goal.id, value, on),
      GoalMoneyAction.release => await repo.release(goal.id, value, on),
    };
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context, true);
      case Err(:final failure):
        setState(() {
          _saving = false;
          _errors = _showFailure(failure);
        });
    }
  }

  /// Field errors with their ARB text; any error without a visible field
  /// goes to a snackbar.
  Map<String, String> _showFailure(Failure failure) {
    if (failure is! ValidationFailure) {
      handleFailure(context, failure);
      return const {};
    }
    final l10n = context.l10n;
    const inline = {'amount', 'toAmount', 'fxRate', 'date'};
    final shown = <String, String>{};
    String? other;
    for (final key in failure.fieldErrors.keys) {
      final message = l10n.goalError(key, action: widget.action);
      if (inline.contains(key)) {
        shown[key] = message;
      } else if (_isTransfer && (key == 'account' || key == 'toAccount')) {
        shown['account'] = message;
      } else {
        other ??= message;
      }
    }
    if (other != null) showMessage(context, other);
    return shown;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final goal = widget.goal;
    final action = widget.action;
    final base = ref.watch(appSettingsProvider).value?.baseCurrency ?? goal.currencyCode;
    final goalAccount = ref.watch(accountsByIdProvider)[goal.accountId];
    final others = [
      for (final a in ref.watch(accountsProvider()).value ?? const <AccountWithBalance>[])
        if (a.account.id != goal.accountId) a.account,
    ];
    final otherId = _otherId ?? (others.isEmpty ? null : others.first.id);
    // Loaded ahead of _save for the locked-account warning.
    final sourceId = switch (action) {
      GoalMoneyAction.deposit => otherId,
      GoalMoneyAction.withdraw => goal.accountId,
      GoalMoneyAction.assign || GoalMoneyAction.release => null,
    };
    if (sourceId != null) ref.watch(savingsProfileProvider(sourceId));
    Account? other;
    for (final a in others) {
      if (a.id == otherId) other = a;
    }
    final source = _sourceCurrency(other);
    final cross = _isTransfer && other != null && other.currencyCode != goal.currencyCode;
    final arrivingAccount = action == GoalMoneyAction.deposit ? goalAccount : other;
    final goalAccountName = goalAccount?.name ?? '';

    final title = switch (action) {
      GoalMoneyAction.deposit => l10n.goalMoneyDepositTitle,
      GoalMoneyAction.withdraw => l10n.goalMoneyWithdrawTitle,
      GoalMoneyAction.assign => l10n.goalMoneyAssignTitle,
      GoalMoneyAction.release => l10n.goalMoneyReleaseTitle,
    };
    final hint = switch (action) {
      GoalMoneyAction.assign => l10n.goalMoneyAssignHint(goalAccountName),
      GoalMoneyAction.release => l10n.goalMoneyReleaseHint(goalAccountName),
      _ => null,
    };

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Insets.lg,
        Insets.md,
        Insets.lg,
        Insets.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: text.titleLarge),
          const SizedBox(height: Insets.xs),
          Text(goal.name, style: text.bodyMedium),
          if (hint != null) ...[
            const SizedBox(height: Insets.sm),
            Text(hint, style: text.bodySmall),
          ],
          const SizedBox(height: Insets.lg),
          if (_isTransfer && others.isEmpty)
            Text(l10n.goalMoneyNoAccounts)
          else ...[
            if (_isTransfer) ...[
              DropdownButtonFormField<String>(
                key: ValueKey('goal-money-account-$otherId'),
                initialValue: otherId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: action == GoalMoneyAction.deposit
                      ? l10n.goalMoneyFromAccount
                      : l10n.goalMoneyToAccount,
                  errorText: _errors['account'],
                ),
                items: [
                  for (final a in others)
                    DropdownMenuItem(
                      value: a.id,
                      child: Text('${a.name} · ${a.currencyCode}', overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (id) {
                  setState(() {
                    _otherId = id;
                    _rate.clear();
                    _toAmount.clear();
                  });
                  for (final a in others) {
                    if (a.id == id) _startPrefill(_sourceCurrency(a));
                  }
                },
              ),
              formGap,
            ],
            AmountField(
              key: const ValueKey('goal-money-amount'),
              controller: _amount,
              currency: Currency.of(source),
              label: action == GoalMoneyAction.deposit
                  ? l10n.goalMoneyAmountSent
                  : l10n.goalMoneyAmount,
              large: true,
              errorText: _errors['amount'],
            ),
            if (cross) ...[
              formGap,
              AmountField(
                key: const ValueKey('goal-money-to-amount'),
                controller: _toAmount,
                currency: arrivingAccount?.currency,
                label: l10n.goalMoneyArriving(arrivingAccount?.name ?? ''),
                helperText: l10n.goalMoneyArrivingHint,
                errorText: _errors['toAmount'],
              ),
            ],
            if (_isTransfer && source != base) ...[
              formGap,
              TextField(
                key: const ValueKey('goal-money-rate'),
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: l10n.goalMoneyRate(source, base),
                  helperText: l10n.goalMoneyRateHint(source, base),
                  helperMaxLines: 2,
                  errorText: _errors['fxRate'],
                ),
              ),
            ],
            formGap,
            DateField(
              value: _date,
              label: l10n.goalMoneyDate,
              errorText: _errors['date'],
              firstDate: _startOn,
              onChanged: (d) => setState(() => _date = d),
            ),
          ],
          const SizedBox(height: Insets.lg),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: Insets.sm,
            children: [
              TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: Text(l10n.goalDialogCancel),
              ),
              FilledButton(
                onPressed: _saving || (_isTransfer && others.isEmpty)
                    ? null
                    : () => _save(other: other, base: base),
                child: Text(l10n.goalMoneySave),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
