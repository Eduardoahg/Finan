import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/money/rounding.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/providers.dart';
import '../domain/extra_payment_savings.dart';
import '../domain/loan.dart';
import '../domain/loan_charges.dart';
import '../domain/loan_payment_defaults.dart';
import '../domain/payment_split.dart';
import '../providers.dart';
import 'confirm_withdrawal.dart';
import 'loan_payment_context.dart';
import 'loan_payment_fields.dart';
import 'loan_payment_inputs.dart';
import 'loan_sheet_frame.dart';
import 'overdue_first_notice.dart';
import 'pay_extra_section.dart';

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
  final _extraPenalty = TextEditingController();
  // The user typed the penalty: amount and date changes stop proposing it.
  bool _penaltyEdited = false;
  ExtraPaymentMode _mode = ExtraPaymentMode.reduceTerm;
  final _interest = TextEditingController();
  final _principal = TextEditingController();
  // Late fee proposed for the chosen date: 0 inside the grace period.
  int _lateFeeMinor = 0;
  // The user typed the late fee: date changes stop proposing it.
  bool _feeEdited = false;
  int _lateDays = 0;
  int _shortMinor = 0;
  int _excessMinor = 0;
  // Excess that can still go to principal after this installment (I2).
  int _offeredMinor = 0;
  // Principal left after this installment.
  int _capMinor = 0;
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
    for (final c in [_amount, _fee, _insurance, _extraPenalty, _interest, _principal]) {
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
    _capMinor = cap;
    _proposePenalty();
    _shortMinor = amountMinor < _leftTotal ? _leftTotal - amountMinor : 0;
  }

  /// An excess is only offered once the installment is paid in full.
  bool get _blocked => LoanPaymentDefaults.blocksPayoff(
    widget.ctx.installments,
    principalMinor: _offeredMinor,
    remainingMinor: _capMinor,
    paidOn: _inputs.paidOn,
    payingId: _installment.id,
  );

  bool get _hasPenaltyTerms => widget.ctx.loan.prepayPenaltyBp > 0;

  /// Penalty on the principal offered as extra, by the loan's terms. Skipped
  /// once the user edited the field.
  void _proposePenalty() {
    if (!_hasPenaltyTerms || _penaltyEdited) return;
    final penalty = LoanCharges.prepayPenalty(
      loan: widget.ctx.loan,
      principalMinor: _offeredMinor,
      paidOn: _inputs.paidOn,
    );
    _extraPenalty.text = _formatter.toEditableText(penalty, _currency);
  }

  int get _penaltyMinor {
    if (!_hasPenaltyTerms) return 0;
    final text = _extraPenalty.text.trim().isEmpty ? '0' : _extraPenalty.text;
    final parsed = MoneyParser.parse(text, _currency);
    return parsed.isOk ? parsed.value! : 0;
  }

  /// Interest the selected mode saves on the offered principal, as it will
  /// be once this installment is paid (so without it in the open rows).
  int get _extraSaving {
    final loan = widget.ctx.loan;
    final rest = loan.remainingPrincipalMinor - _left.principalMinor;
    final saved = ExtraPaymentSavings.compute(
      loan: loan.copyWith(remainingPrincipalMinor: rest < 0 ? 0 : rest),
      installments: [
        for (final i in widget.ctx.installments)
          if (i.id != _installment.id) i,
      ],
      principalMinor: _offeredMinor,
      payments: widget.ctx.payments,
      rateChanges: widget.ctx.rateChanges,
    );
    return (_mode == ExtraPaymentMode.reduceTerm ? saved.reduceTerm : saved.lowerInstallment) -
        _penaltyMinor;
  }

  /// Late fee for the chosen date (the loan's rules, minus what was already
  /// charged on this installment). The user confirms or edits it; once
  /// edited, only whether the fee line shows follows the date.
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
    if (_feeEdited) return;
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
    final penalty = MoneyParser.parse(
      _hasPenaltyTerms && _offeredMinor > 0 ? _extraPenalty.text : '0',
      _currency,
    );
    if (!penalty.isOk) errors['penalty'] = penalty.message!;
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
    // A capped excess is not recorded, so the account is not debited for it
    // either (as with one currency): scale the account amount to what the
    // loan takes, half-even. Fees count on both sides.
    var accountAmount = fx.accountAmountMinor;
    if (accountAmount != null && offered < excess) {
      final fees = chosen.feeMinor + (offered > 0 ? penalty.value! : 0);
      final recorded = _leftTotal + offered + fees;
      final typed = total + fees;
      accountAmount = divRoundHalfEven(
        BigInt.from(accountAmount) * BigInt.from(recorded),
        BigInt.from(typed),
      ).toInt();
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    if (!await confirmLoanPayment(
      context,
      ref,
      widget.ctx,
      accountMinor:
          accountAmount ??
          chosen.feeMinor +
              chosen.insuranceMinor +
              chosen.interestMinor +
              chosen.principalMinor +
              offered +
              (offered > 0 ? penalty.value! : 0),
      paidOn: _inputs.paidOn,
    )) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    if (!mounted) return;
    final result = await ref
        .read(loanRepositoryProvider)
        .payInstallment(
          widget.ctx.loan.id,
          parts: chosen,
          paidOn: _inputs.paidOn,
          extraPrincipalMinor: offered,
          extraMode: _mode,
          extraFeeMinor: offered > 0 ? penalty.value! : 0,
          accountAmountMinor: accountAmount,
          fxRateE8: fx.fxRateE8,
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context, true);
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
        if (_blocked && _errors['amount'] == null) const OverdueFirstNotice(),
        if (_offeredMinor > 0)
          PayExtraSection(
            offeredMinor: _offeredMinor,
            code: code,
            currency: _currency,
            mode: _mode,
            onMode: (m) => setState(() => _mode = m),
            showModes: widget.ctx.loan.interestMethod != InterestMethod.interestOnly,
            penalty: _extraPenalty,
            hasPenalty: _hasPenaltyTerms,
            penaltyError: _errors['penalty'],
            onPenaltyChanged: (_) => setState(() => _penaltyEdited = true),
            savingMinor: _extraSaving,
            netOfPenalty: _penaltyMinor > 0,
          ),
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
              onChanged: (_) => _feeEdited = true,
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
            _proposePenalty();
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
