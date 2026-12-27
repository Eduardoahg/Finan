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
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/providers.dart';
import '../domain/extra_payment_savings.dart';
import '../domain/loan.dart';
import '../domain/loan_charges.dart';
import '../domain/loan_payment_defaults.dart';
import '../providers.dart';
import 'confirm_withdrawal.dart';
import 'loan_payment_context.dart';
import 'loan_payment_fields.dart';
import 'loan_payment_inputs.dart';
import 'loan_sheet_frame.dart';
import 'overdue_first_notice.dart';

/// "Abono extra": principal-only payment. "Reducir plazo" comes selected;
/// each option shows the interest it saves, net of the prepayment penalty
/// (proposed from the loan's terms, editable, never charged unconfirmed).
class ExtraPaymentSheet extends ConsumerWidget {
  const ExtraPaymentSheet({super.key, required this.loanId});

  final String loanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctx = ref.watch(loanPaymentContextProvider(loanId));
    if (ctx == null) {
      return const Padding(
        padding: EdgeInsets.all(Insets.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return _ExtraForm(ctx: ctx);
  }
}

class _ExtraForm extends ConsumerStatefulWidget {
  const _ExtraForm({required this.ctx});

  final LoanPaymentContext ctx;

  @override
  ConsumerState<_ExtraForm> createState() => _ExtraFormState();
}

class _ExtraFormState extends ConsumerState<_ExtraForm> {
  static const _formatter = MoneyFormatter();

  late final LoanPaymentInputs _inputs = LoanPaymentInputs(widget.ctx);
  late final Currency _currency = Currency.of(widget.ctx.loan.currencyCode);
  final _amount = TextEditingController();
  final _penalty = TextEditingController();
  // The user typed the penalty: amount and date changes stop proposing it.
  bool _penaltyEdited = false;
  ExtraPaymentMode _mode = ExtraPaymentMode.reduceTerm;
  ({int reduceTerm, int lowerInstallment}) _savings = (reduceTerm: 0, lowerInstallment: 0);
  int _amountMinor = 0;
  // Principal still owed when the amount is above it (I2); null otherwise.
  int? _capMinor;
  Map<String, String> _errors = const {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _recompute();
    _proposePenalty();
    final repo = ref.read(transactionRepositoryProvider);
    _inputs.prefillRate(repo, widget.ctx.baseCurrency).then((changed) {
      if (changed && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    _penalty.dispose();
    _inputs.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_ExtraForm old) {
    super.didUpdateWidget(old);
    // The loan may change under the sheet (e.g. right after paying the
    // installment whose excess opened it).
    if (old.ctx != widget.ctx) _recompute();
  }

  void _recompute() {
    _savings = _savingsFor(_amountMinor);
    final remaining = widget.ctx.loan.remainingPrincipalMinor;
    _capMinor = _amountMinor > remaining ? (remaining < 0 ? 0 : remaining) : null;
  }

  bool get _blocked => LoanPaymentDefaults.blocksPayoff(
    widget.ctx.installments,
    principalMinor: _amountMinor,
    remainingMinor: widget.ctx.loan.remainingPrincipalMinor,
    paidOn: _inputs.paidOn,
  );

  bool get _interestOnly => widget.ctx.loan.interestMethod == InterestMethod.interestOnly;

  bool get _hasPenaltyTerms => widget.ctx.loan.prepayPenaltyBp > 0;

  /// Penalty on the principal this payment will apply (capped at what is
  /// owed), by the loan's terms. Skipped once the user edited the field.
  void _proposePenalty() {
    if (!_hasPenaltyTerms || _penaltyEdited) return;
    final applied = _capMinor ?? _amountMinor;
    final penalty = LoanCharges.prepayPenalty(
      loan: widget.ctx.loan,
      principalMinor: applied,
      paidOn: _inputs.paidOn,
    );
    _penalty.text = _formatter.toEditableText(penalty, _currency);
  }

  /// The penalty in the field; 0 when it is hidden, empty or invalid.
  int get _penaltyMinor {
    if (!_hasPenaltyTerms) return 0;
    final parsed = MoneyParser.parse(_penalty.text.trim().isEmpty ? '0' : _penalty.text, _currency);
    return parsed.isOk ? parsed.value! : 0;
  }

  ({int reduceTerm, int lowerInstallment}) _savingsFor(int amountMinor) =>
      ExtraPaymentSavings.compute(
        loan: widget.ctx.loan,
        installments: widget.ctx.installments,
        principalMinor: amountMinor,
        payments: widget.ctx.payments,
        rateChanges: widget.ctx.rateChanges,
      );

  void _onAmount(String text) {
    final parsed = MoneyParser.parse(text, _currency);
    setState(() {
      _amountMinor = parsed.isOk ? parsed.value! : 0;
      _recompute();
      _proposePenalty();
    });
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final errors = <String, String>{};
    final amount = MoneyParser.parse(_amount.text, _currency);
    if (!amount.isOk) errors['amount'] = amount.message!;
    final penalty = MoneyParser.parse(_hasPenaltyTerms ? _penalty.text : '0', _currency);
    if (!penalty.isOk) errors['penalty'] = penalty.message!;
    final fx = _inputs.read(l10n, errors);
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    if (!await confirmLoanPayment(
      context,
      ref,
      widget.ctx,
      accountMinor: fx.accountAmountMinor ?? amount.value! + penalty.value!,
      paidOn: _inputs.paidOn,
    )) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    if (!mounted) return;
    final result = await ref
        .read(loanRepositoryProvider)
        .payExtra(
          widget.ctx.loan.id,
          principalMinor: amount.value!,
          mode: _mode,
          feeMinor: penalty.value!,
          paidOn: _inputs.paidOn,
          accountAmountMinor: fx.accountAmountMinor,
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
    return LoanSheetFrame(
      title: l10n.loanExtraTitle,
      saveLabel: l10n.loanExtraSave,
      saving: _saving,
      onSave: _save,
      children: [
        AmountField(
          key: const ValueKey('loan-extra-amount'),
          controller: _amount,
          currency: _currency,
          label: l10n.loanExtraAmount,
          large: true,
          errorText: _errors['amount'],
          onChanged: _onAmount,
        ),
        if (_capMinor != null)
          Padding(
            padding: const EdgeInsets.only(top: Insets.sm),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: context.finanColors.warning),
                const SizedBox(width: Insets.sm),
                Expanded(child: Text(l10n.loanExtraOverRemaining)),
                AmountText(_capMinor!, code),
              ],
            ),
          ),
        if (_blocked && _errors['amount'] == null) const OverdueFirstNotice(),
        if (_hasPenaltyTerms)
          Padding(
            padding: const EdgeInsets.only(top: Insets.md),
            child: AmountField(
              key: const ValueKey('loan-extra-penalty'),
              controller: _penalty,
              currency: _currency,
              label: l10n.loanExtraPenalty,
              helperText: l10n.loanExtraPenaltyHint,
              errorText: _errors['penalty'],
              onChanged: (_) => setState(() => _penaltyEdited = true),
            ),
          ),
        const SizedBox(height: Insets.md),
        // Interest-only loans have nothing to replan.
        if (_interestOnly)
          _SavingLine(
            savingMinor: _savings.reduceTerm - _penaltyMinor,
            net: _penaltyMinor > 0,
            code: code,
          )
        else ...[
          _ModeOption(
            mode: ExtraPaymentMode.reduceTerm,
            title: l10n.loanExtraReduceTerm,
            hint: l10n.loanExtraReduceTermHint,
            savingMinor: _savings.reduceTerm - _penaltyMinor,
            net: _penaltyMinor > 0,
            code: code,
            selected: _mode == ExtraPaymentMode.reduceTerm,
            onTap: () => setState(() => _mode = ExtraPaymentMode.reduceTerm),
          ),
          _ModeOption(
            mode: ExtraPaymentMode.lowerInstallment,
            title: l10n.loanExtraLowerInstallment,
            hint: l10n.loanExtraLowerInstallmentHint,
            savingMinor: _savings.lowerInstallment - _penaltyMinor,
            net: _penaltyMinor > 0,
            code: code,
            selected: _mode == ExtraPaymentMode.lowerInstallment,
            onTap: () => setState(() => _mode = ExtraPaymentMode.lowerInstallment),
          ),
        ],
        formGap,
        LoanPaymentFields(
          inputs: _inputs,
          accountName: widget.ctx.account.name,
          baseCurrency: widget.ctx.baseCurrency,
          errors: _errors,
          firstDate: LocalDates.parse(widget.ctx.loan.startOn),
          onDate: (d) => setState(() {
            _inputs.paidOn = LocalDates.format(d);
            _proposePenalty();
          }),
        ),
      ],
    );
  }
}

/// Interest the extra payment saves.
class _SavingLine extends StatelessWidget {
  const _SavingLine({required this.savingMinor, required this.net, required this.code});

  final int savingMinor;

  /// [savingMinor] is net of a prepayment penalty.
  final bool net;
  final String code;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: Insets.xs,
    children: [
      Text(net ? context.l10n.loanExtraSavingNet : context.l10n.loanExtraSaving),
      AmountText(savingMinor, code, textAlign: TextAlign.start),
    ],
  );
}

/// One replanning option: radio icon, title, hint and interest saved.
class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.mode,
    required this.title,
    required this.hint,
    required this.savingMinor,
    required this.net,
    required this.code,
    required this.selected,
    required this.onTap,
  });

  final ExtraPaymentMode mode;
  final String title;
  final String hint;
  final int savingMinor;

  /// [savingMinor] is net of a prepayment penalty.
  final bool net;
  final String code;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    return ListTile(
      key: ValueKey('loan-extra-${mode.name}'),
      contentPadding: EdgeInsets.zero,
      selected: selected,
      selectedColor: colors.warning,
      onTap: onTap,
      leading: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked),
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(hint),
          _SavingLine(savingMinor: savingMinor, net: net, code: code),
        ],
      ),
    );
  }
}
