import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/providers.dart';
import '../providers.dart';
import 'confirm_withdrawal.dart';
import 'loan_payment_context.dart';
import 'loan_payment_fields.dart';
import 'loan_payment_inputs.dart';
import 'loan_sheet_frame.dart';

/// "Registrar abono" on a loan without term: principal and optional interest.
class UnscheduledPaymentSheet extends ConsumerWidget {
  const UnscheduledPaymentSheet({super.key, required this.loanId});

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
    return _RepayForm(ctx: ctx);
  }
}

class _RepayForm extends ConsumerStatefulWidget {
  const _RepayForm({required this.ctx});

  final LoanPaymentContext ctx;

  @override
  ConsumerState<_RepayForm> createState() => _RepayFormState();
}

class _RepayFormState extends ConsumerState<_RepayForm> {
  late final LoanPaymentInputs _inputs = LoanPaymentInputs(widget.ctx);
  late final Currency _currency = Currency.of(widget.ctx.loan.currencyCode);
  final _principal = TextEditingController();
  final _interest = TextEditingController();
  Map<String, String> _errors = const {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(transactionRepositoryProvider);
    _inputs.prefillRate(repo, widget.ctx.baseCurrency).then((changed) {
      if (changed && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _principal.dispose();
    _interest.dispose();
    _inputs.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final errors = <String, String>{};
    final principal = MoneyParser.parse(_principal.text, _currency);
    if (!principal.isOk) errors['amount'] = principal.message!;
    final interestText = _interest.text.trim();
    final interest = MoneyParser.parse(interestText.isEmpty ? '0' : interestText, _currency);
    if (!interest.isOk) errors['interest'] = interest.message!;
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
      accountMinor: fx.accountAmountMinor ?? principal.value! + interest.value!,
      paidOn: _inputs.paidOn,
    )) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    if (!mounted) return;
    final result = await ref
        .read(loanRepositoryProvider)
        .recordUnscheduled(
          widget.ctx.loan.id,
          principalMinor: principal.value!,
          interestMinor: interest.value!,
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
    return LoanSheetFrame(
      title: l10n.loanRepayTitle,
      saveLabel: l10n.loanExtraSave,
      saving: _saving,
      onSave: _save,
      children: [
        AmountField(
          key: const ValueKey('loan-repay-principal'),
          controller: _principal,
          currency: _currency,
          label: l10n.loanRepayPrincipal,
          large: true,
          errorText: _errors['amount'],
        ),
        formGap,
        AmountField(
          key: const ValueKey('loan-repay-interest'),
          controller: _interest,
          currency: _currency,
          label: l10n.loanRepayInterest,
          errorText: _errors['interest'],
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
