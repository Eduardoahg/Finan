import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../domain/loan_terms_extra.dart';
import '../providers.dart';
import 'loan_labels.dart';
import 'loan_sheet_frame.dart';

enum InsuranceSheetMode { add, changeAmount, end }

/// Adds an insurance, changes its amount from a date, or ends it. The
/// repository reprices the unpaid open installments; its refusals show
/// inline.
class InsuranceSheet extends ConsumerStatefulWidget {
  const InsuranceSheet({super.key, required this.loan, required this.mode, this.insurance});

  final Loan loan;
  final InsuranceSheetMode mode;

  /// The insurance to change or end; null when adding.
  final LoanInsurance? insurance;

  @override
  ConsumerState<InsuranceSheet> createState() => _InsuranceSheetState();
}

class _InsuranceSheetState extends ConsumerState<InsuranceSheet> {
  final _amount = TextEditingController();
  final _label = TextEditingController();
  InsuranceKind _kind = InsuranceKind.life;
  late String _date = LocalDates.format(ref.read(clockProvider).now());
  Map<String, String> _errors = const {};
  bool _saving = false;

  late final Currency _currency = Currency.of(widget.loan.currencyCode);

  @override
  void dispose() {
    _amount.dispose();
    _label.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final repo = ref.read(loanRepositoryProvider);
    final mode = widget.mode;
    int? amount;
    if (mode != InsuranceSheetMode.end) {
      final parsed = MoneyParser.parse(_amount.text, _currency);
      if (!parsed.isOk || parsed.value! <= 0) {
        setState(() => _errors = {'amount': parsed.message ?? l10n.loanInsuranceAmountInvalid});
        return;
      }
      amount = parsed.value;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final label = _label.text.trim();
    final Result<void> result = switch (mode) {
      InsuranceSheetMode.add => await repo.addInsurance(
        widget.loan.id,
        LoanInsuranceDraft(
          kind: _kind,
          label: label.isEmpty ? null : label,
          amountMinor: amount!,
          effectiveOn: _date,
        ),
      ),
      InsuranceSheetMode.changeAmount => await repo.changeInsuranceAmount(
        widget.insurance!.id,
        amountMinor: amount!,
        fromOn: _date,
      ),
      InsuranceSheetMode.end => await repo.endInsurance(widget.insurance!.id, endsOn: _date),
    };
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context, true);
      case Err(:final failure):
        final keys = failure is ValidationFailure ? failure.fieldErrors.keys.toSet() : <String>{};
        setState(() {
          _saving = false;
          _errors = {
            if (keys.any({'date', 'fromOn', 'endsOn'}.contains))
              'date': l10n.loanInsuranceDateInvalid,
            if (keys.contains('amount')) 'amount': l10n.loanInsuranceAmountInvalid,
            if (keys.contains('insurances')) 'label': l10n.loanInsuranceNameTooLong,
          };
        });
        if (_errors.isEmpty) showMessage(context, l10n.loanInsuranceFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mode = widget.mode;
    final insurance = widget.insurance;
    final (title, dateLabel, saveLabel) = switch (mode) {
      InsuranceSheetMode.add => (
        l10n.loanInsuranceAdd,
        l10n.loanInsuranceFrom,
        l10n.loanInsuranceSave,
      ),
      InsuranceSheetMode.changeAmount => (
        l10n.loanInsuranceChangeTitle,
        l10n.loanInsuranceChangeFrom,
        l10n.loanInsuranceChangeSave,
      ),
      InsuranceSheetMode.end => (
        l10n.loanInsuranceEndTitle,
        l10n.loanInsuranceEndFrom,
        l10n.loanInsuranceEndSave,
      ),
    };
    return LoanSheetFrame(
      title: title,
      subtitle: insurance == null
          ? null
          : insurance.label ?? l10n.insuranceKindLabel(insurance.kind),
      saveLabel: saveLabel,
      saving: _saving,
      onSave: _save,
      children: [
        if (mode == InsuranceSheetMode.add) ...[
          DropdownButtonFormField<InsuranceKind>(
            key: const ValueKey('loan-insurance-sheet-kind'),
            initialValue: _kind,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.loanInsuranceKind),
            items: [
              for (final k in InsuranceKind.values)
                DropdownMenuItem(value: k, child: Text(l10n.insuranceKindLabel(k))),
            ],
            onChanged: (v) => setState(() => _kind = v ?? _kind),
          ),
          formGap,
          TextField(
            key: const ValueKey('loan-insurance-sheet-label'),
            controller: _label,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.loanInsuranceLabel,
              errorText: _errors['label'],
            ),
          ),
          formGap,
        ],
        if (mode != InsuranceSheetMode.end) ...[
          AmountField(
            key: const ValueKey('loan-insurance-sheet-amount'),
            controller: _amount,
            currency: _currency,
            label: l10n.loanInsuranceAmount,
            errorText: _errors['amount'],
          ),
          formGap,
        ],
        DateField(
          value: LocalDates.parse(_date),
          label: dateLabel,
          errorText: _errors['date'],
          firstDate: LocalDates.parse(widget.loan.startOn),
          onChanged: (d) => setState(() => _date = LocalDates.format(d)),
        ),
      ],
    );
  }
}
