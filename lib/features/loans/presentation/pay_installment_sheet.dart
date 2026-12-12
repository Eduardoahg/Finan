import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/providers.dart';
import '../domain/loan.dart';
import '../domain/loan_charges.dart';
import '../domain/loan_payment_defaults.dart';
import '../domain/payment_split.dart';
import '../providers.dart';
import 'loan_payment_context.dart';
import 'loan_payment_fields.dart';
import 'loan_payment_inputs.dart';
import 'loan_sheet_frame.dart';

/// What is left after paying an installment with more than it owed: the
/// excess (loan currency), its share of the account amount and the date.
typedef PayInstallmentResult = ({int excessMinor, int? excessAccountMinor, String paidOn});

/// "Registrar pago": pays the oldest open installment. Proposes what is
/// left of it, split insurance → interest → principal (editable), and a
/// late fee on top when it is overdue (editable, never charged unconfirmed).
class PayInstallmentSheet extends ConsumerWidget {
  const PayInstallmentSheet({super.key, required this.loanId});

  final String loanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctx = ref.watch(loanPaymentContextProvider(loanId));
    final charged = ref.watch(chargedLateFeesProvider(loanId)).value;
    if (ctx == null || charged == null) {
      return const Padding(
        padding: EdgeInsets.all(Insets.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final installment = ctx.oldestOpen;
    if (installment == null) {
      return Padding(
        padding: const EdgeInsets.all(Insets.xl),
        child: Text(context.l10n.loanPayNothingDue),
      );
    }
    return _PayForm(ctx: ctx, installment: installment, charged: charged[installment.id] ?? 0);
  }
}

class _PayForm extends ConsumerStatefulWidget {
  const _PayForm({required this.ctx, required this.installment, required this.charged});

  final LoanPaymentContext ctx;
  final LoanInstallment installment;

  /// Late fees already charged on [installment] (loan currency).
  final int charged;

  @override
  ConsumerState<_PayForm> createState() => _PayFormState();
}

class _PayFormState extends ConsumerState<_PayForm> {
  static const _formatter = MoneyFormatter();

  late final LoanPaymentInputs _inputs = LoanPaymentInputs(widget.ctx);
  late final Currency _currency = Currency.of(widget.ctx.loan.currencyCode);
  // Fixed when the sheet opens: the installment this payment applies to.
  late final LoanInstallment _installment = widget.installment;
  late final SplitParts _paid = widget.ctx.paidFor(_installment);
  late final SplitParts _left = PaymentSplit.remaining(_installment, paid: _paid);
  late final int _leftTotal =
      _left.feeMinor + _left.insuranceMinor + _left.interestMinor + _left.principalMinor;
  final _amount = TextEditingController();
  final _fee = TextEditingController();
  final _insurance = TextEditingController();
  final _interest = TextEditingController();
  final _principal = TextEditingController();
  // Late fee proposed for the chosen date: 0 inside the grace period.
  int _lateFeeMinor = 0;
  int _lateDays = 0;
  int _shortMinor = 0;
  int _excessMinor = 0;
  // Excess that can still go to principal after this installment (I2).
  int _offeredMinor = 0;
  Map<String, String> _errors = const {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _amount.text = _formatter.toEditableText(_leftTotal, _currency);
    _propose(_leftTotal);
    _proposeLateFee();
    final repo = ref.read(transactionRepositoryProvider);
    _inputs.prefillRate(repo, widget.ctx.baseCurrency).then((changed) {
      if (changed && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    for (final c in [_amount, _fee, _insurance, _interest, _principal]) {
      c.dispose();
    }
    _inputs.dispose();
    super.dispose();
  }

  /// Fills the split for [amountMinor] and the partial / excess notices.
  void _propose(int amountMinor) {
    final proposal = PaymentSplit.propose(
      installment: _installment,
      amountMinor: amountMinor,
      paid: _paid,
    );
    _insurance.text = _formatter.toEditableText(proposal.parts.insuranceMinor, _currency);
    _interest.text = _formatter.toEditableText(proposal.parts.interestMinor, _currency);
    _principal.text = _formatter.toEditableText(proposal.parts.principalMinor, _currency);
    _excessMinor = proposal.excessMinor;
    final room = widget.ctx.loan.remainingPrincipalMinor - proposal.parts.principalMinor;
    final cap = room < 0 ? 0 : room;
    _offeredMinor = _excessMinor < cap ? _excessMinor : cap;
    _shortMinor = amountMinor < _leftTotal ? _leftTotal - amountMinor : 0;
  }

  /// Late fee for the chosen date (the loan's rules, minus what was already
  /// charged on this installment). The user confirms or edits it.
  void _proposeLateFee() {
    final late = LoanCharges.lateFee(
      loan: widget.ctx.loan,
      installment: _installment,
      pendingMinor: _leftTotal,
      paidOn: _inputs.paidOn,
      alreadyChargedMinor: widget.charged,
    );
    _lateFeeMinor = late.amountMinor;
    _lateDays = late.daysLate;
    _fee.text = _formatter.toEditableText(late.amountMinor, _currency);
  }

  void _onAmount(String text) {
    final parsed = MoneyParser.parse(text, _currency);
    if (!parsed.isOk || parsed.value! <= 0) return;
    setState(() => _propose(parsed.value!));
  }

  int? _part(TextEditingController c, String key, Map<String, String> errors) {
    final parsed = MoneyParser.parse(c.text.trim().isEmpty ? '0' : c.text, _currency);
    if (!parsed.isOk) errors[key] = parsed.message!;
    return parsed.value;
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final errors = <String, String>{};
    final amount = MoneyParser.parse(_amount.text, _currency);
    if (!amount.isOk) errors['amount'] = amount.message!;
    final fee = _lateFeeMinor > 0 ? _part(_fee, 'fee', errors) : 0;
    final insurance = _left.insuranceMinor > 0 ? _part(_insurance, 'insurance', errors) : 0;
    final interest = _part(_interest, 'interest', errors);
    final principal = _part(_principal, 'principal', errors);
    SplitParts? parts;
    if (errors.isEmpty) {
      parts = (
        feeMinor: fee!,
        insuranceMinor: insurance!,
        interestMinor: interest!,
        principalMinor: principal!,
      );
      for (final key in PaymentSplit.overRemaining(_installment, parts, paid: _paid)) {
        errors[key] = l10n.loanPayPartTooHigh;
      }
      final expected = amount.value! < _leftTotal ? amount.value! : _leftTotal;
      // The late fee is outside the installment: it never counts here.
      final sum = parts.insuranceMinor + parts.interestMinor + parts.principalMinor;
      if (errors.isEmpty && sum != expected) errors['split'] = l10n.loanPaySplitMismatch;
    }
    final fx = _inputs.read(l10n, errors);
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }

    final total = amount.value!;
    final excess = total > _leftTotal ? total - _leftTotal : 0;
    // Never above the principal left after this installment (I2).
    final chosen = parts!;
    final room = widget.ctx.loan.remainingPrincipalMinor - chosen.principalMinor;
    final offered = excess < room ? excess : (room < 0 ? 0 : room);
    var accountAmount = fx.accountAmountMinor;
    int? excessAccount;
    if (accountAmount != null && excess > 0) {
      // The late fee belongs to the installment side of the account amount.
      final split = LoanPaymentDefaults.splitAccountAmount(
        accountAmountMinor: accountAmount,
        installmentMinor: _leftTotal + chosen.feeMinor,
        totalMinor: total + chosen.feeMinor,
      );
      accountAmount = split.installmentMinor;
      // The share of a capped excess, scaled half-even.
      excessAccount = LoanPaymentDefaults.splitAccountAmount(
        accountAmountMinor: split.extraMinor,
        installmentMinor: offered,
        totalMinor: excess,
      ).installmentMinor;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final result = await ref
        .read(loanRepositoryProvider)
        .payInstallment(
          widget.ctx.loan.id,
          parts: chosen,
          paidOn: _inputs.paidOn,
          accountAmountMinor: accountAmount,
          fxRateE8: fx.fxRateE8,
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        final PayInstallmentResult done = (
          excessMinor: offered,
          excessAccountMinor: offered > 0 ? excessAccount : null,
          paidOn: _inputs.paidOn,
        );
        Navigator.pop(context, done);
      case Err(:final failure):
        setState(() {
          _saving = false;
          _errors = _inputs.showFailure(
            context,
            l10n,
            failure,
            inline: const {'amount', 'paidOn', 'fxRate', 'accountAmount'},
          );
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final code = widget.ctx.loan.currencyCode;
    Widget part(String key, String label, TextEditingController c) => Padding(
      padding: const EdgeInsets.only(bottom: Insets.md),
      child: AmountField(
        key: ValueKey('loan-pay-$key'),
        controller: c,
        currency: _currency,
        label: label,
        errorText: _errors[key],
      ),
    );

    return LoanSheetFrame(
      title: l10n.loanPayTitle,
      subtitle: l10n.loanPayInstallment(
        _installment.seq,
        LocalDates.short(LocalDates.parse(_installment.dueOn)),
      ),
      saveLabel: l10n.loanPaySave,
      saving: _saving,
      onSave: _save,
      children: [
        AmountField(
          key: const ValueKey('loan-pay-amount'),
          controller: _amount,
          currency: _currency,
          label: l10n.loanPayAmount,
          large: true,
          errorText: _errors['amount'],
          onChanged: _onAmount,
        ),
        if (_shortMinor > 0) _Notice(text: l10n.loanPayPartial, minor: _shortMinor, code: code),
        if (_excessMinor > 0)
          _offeredMinor == _excessMinor
              ? _Notice(text: l10n.loanPayExcess, minor: _excessMinor, code: code)
              : _Notice(text: l10n.loanPayExcessCapped, minor: _offeredMinor, code: code),
        SectionLabel(l10n.loanPaySplit),
        if (_left.insuranceMinor > 0) part('insurance', l10n.loanPreviewInsurance, _insurance),
        part('interest', l10n.loanPayInterest, _interest),
        part('principal', l10n.loanPayPrincipal, _principal),
        if (_lateFeeMinor > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: Insets.md),
            child: AmountField(
              key: const ValueKey('loan-pay-fee'),
              controller: _fee,
              currency: _currency,
              label: l10n.loanPayLateFee(_lateDays),
              helperText: l10n.loanPayLateFeeHint,
              errorText: _errors['fee'],
            ),
          ),
        if (_errors['split'] != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Insets.md),
            child: Text(_errors['split']!, style: TextStyle(color: context.finanColors.error)),
          ),
        LoanPaymentFields(
          inputs: _inputs,
          accountName: widget.ctx.account.name,
          baseCurrency: widget.ctx.baseCurrency,
          errors: _errors,
          firstDate: LocalDates.parse(widget.ctx.loan.startOn),
          onDate: (d) => setState(() {
            _inputs.paidOn = LocalDates.format(d);
            _proposeLateFee();
          }),
        ),
      ],
    );
  }
}

/// Amber notice with icon, text and amount (the color is not the only cue).
class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.minor, required this.code});

  final String text;
  final int minor;
  final String code;

  @override
  Widget build(BuildContext context) {
    final warning = context.finanColors.warning;
    return Padding(
      padding: const EdgeInsets.only(top: Insets.sm),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: warning),
          const SizedBox(width: Insets.sm),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
          AmountText(minor, code),
        ],
      ),
    );
  }
}
