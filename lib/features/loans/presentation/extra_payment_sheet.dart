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
import '../providers.dart';
import 'loan_payment_context.dart';
import 'loan_payment_fields.dart';
import 'loan_payment_inputs.dart';
import 'loan_sheet_frame.dart';

/// Optional prefill, e.g. the excess of an installment payment.
typedef ExtraPaymentPrefill = ({int amountMinor, int? accountAmountMinor, String paidOn});

/// "Abono extra": principal-only payment. "Reducir plazo" comes selected;
/// each option shows the interest it saves.
class ExtraPaymentSheet extends ConsumerWidget {
  const ExtraPaymentSheet({super.key, required this.loanId, this.prefill});

  final String loanId;
  final ExtraPaymentPrefill? prefill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctx = ref.watch(loanPaymentContextProvider(loanId));
    if (ctx == null) {
      return const Padding(
        padding: EdgeInsets.all(Insets.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return _ExtraForm(ctx: ctx, prefill: prefill);
  }
}

class _ExtraForm extends ConsumerStatefulWidget {
  const _ExtraForm({required this.ctx, this.prefill});

  final LoanPaymentContext ctx;
  final ExtraPaymentPrefill? prefill;

  @override
  ConsumerState<_ExtraForm> createState() => _ExtraFormState();
}

class _ExtraFormState extends ConsumerState<_ExtraForm> {
  static const _formatter = MoneyFormatter();

  late final LoanPaymentInputs _inputs = LoanPaymentInputs(
    widget.ctx,
    paidOn: widget.prefill?.paidOn,
  );
  late final Currency _currency = Currency.of(widget.ctx.loan.currencyCode);
  final _amount = TextEditingController();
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
    final p = widget.prefill;
    if (p != null) {
      _amount.text = _formatter.toEditableText(p.amountMinor, _currency);
      final account = p.accountAmountMinor;
      if (account != null) {
        _inputs.accountAmount.text = _formatter.toEditableText(account, _inputs.accountCurrency);
      }
      _amountMinor = p.amountMinor;
    }
    _recompute();
    final repo = ref.read(transactionRepositoryProvider);
    _inputs.prefillRate(repo, widget.ctx.baseCurrency).then((changed) {
      if (changed && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _amount.dispose();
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

  ({int reduceTerm, int lowerInstallment}) _savingsFor(int amountMinor) =>
      ExtraPaymentSavings.compute(
        loan: widget.ctx.loan,
        installments: widget.ctx.installments,
        principalMinor: amountMinor,
        payments: widget.ctx.payments,
      );

  void _onAmount(String text) {
    final parsed = MoneyParser.parse(text, _currency);
    setState(() {
      _amountMinor = parsed.isOk ? parsed.value! : 0;
      _recompute();
    });
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final errors = <String, String>{};
    final amount = MoneyParser.parse(_amount.text, _currency);
    if (!amount.isOk) errors['amount'] = amount.message!;
    final fx = _inputs.read(l10n, errors);
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final result = await ref
        .read(loanRepositoryProvider)
        .payExtra(
          widget.ctx.loan.id,
          principalMinor: amount.value!,
          mode: _mode,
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
        const SizedBox(height: Insets.md),
        _ModeOption(
          mode: ExtraPaymentMode.reduceTerm,
          title: l10n.loanExtraReduceTerm,
          hint: l10n.loanExtraReduceTermHint,
          savingMinor: _savings.reduceTerm,
          code: code,
          selected: _mode == ExtraPaymentMode.reduceTerm,
          onTap: () => setState(() => _mode = ExtraPaymentMode.reduceTerm),
        ),
        _ModeOption(
          mode: ExtraPaymentMode.lowerInstallment,
          title: l10n.loanExtraLowerInstallment,
          hint: l10n.loanExtraLowerInstallmentHint,
          savingMinor: _savings.lowerInstallment,
          code: code,
          selected: _mode == ExtraPaymentMode.lowerInstallment,
          onTap: () => setState(() => _mode = ExtraPaymentMode.lowerInstallment),
        ),
        formGap,
        LoanPaymentFields(
          inputs: _inputs,
          accountName: widget.ctx.account.name,
          baseCurrency: widget.ctx.baseCurrency,
          errors: _errors,
          firstDate: LocalDates.parse(widget.ctx.loan.startOn),
          onDate: (d) => setState(() => _inputs.paidOn = LocalDates.format(d)),
        ),
      ],
    );
  }
}

/// One replanning option: radio icon, title, hint and interest saved.
class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.mode,
    required this.title,
    required this.hint,
    required this.savingMinor,
    required this.code,
    required this.selected,
    required this.onTap,
  });

  final ExtraPaymentMode mode;
  final String title;
  final String hint;
  final int savingMinor;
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
          Row(
            children: [
              Text(context.l10n.loanExtraSaving),
              const SizedBox(width: Insets.xs),
              AmountText(savingMinor, code, textAlign: TextAlign.start),
            ],
          ),
        ],
      ),
    );
  }
}
