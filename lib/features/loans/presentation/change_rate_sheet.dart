import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/decimal_parser.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../domain/loan_rate.dart';
import '../providers.dart';
import 'loan_sheet_frame.dart';

/// "Cambiar tasa": a new annual rate from a date, typed as annual or per
/// period (stored annual, converted exactly).
class ChangeRateSheet extends ConsumerStatefulWidget {
  const ChangeRateSheet({super.key, required this.loan});

  final Loan loan;

  @override
  ConsumerState<ChangeRateSheet> createState() => _ChangeRateSheetState();
}

class _ChangeRateSheetState extends ConsumerState<ChangeRateSheet> {
  final _rate = TextEditingController();
  RateEntry _entry = RateEntry.annual;
  late String _effectiveOn = LocalDates.format(ref.read(clockProvider).now());
  Map<String, String> _errors = const {};
  bool _saving = false;

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final loan = widget.loan;
    final errors = <String, String>{};
    var rateBp = 0;
    final parsed = DecimalParser.parseScaled(_rate.text, 2);
    if (parsed.isOk) {
      rateBp = parsed.value!;
    } else {
      errors['rate'] = l10n.loanFormInvalidRate;
    }
    if (errors.isEmpty && _entry == RateEntry.perPeriod) {
      final annual = LoanRate.toAnnualBp(rateBp, loan.frequency, loan.intervalDays);
      if (annual == null) {
        errors['rate'] = l10n.loanFormRateNotExact;
      } else {
        rateBp = annual;
      }
    }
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
        .changeRate(loan.id, effectiveOn: _effectiveOn, rateBp: rateBp);
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context, true);
      case Err(:final failure):
        final keys = failure is ValidationFailure ? failure.fieldErrors.keys : const <String>[];
        setState(() {
          _saving = false;
          _errors = {
            if (keys.contains('effectiveOn')) 'effectiveOn': l10n.loanRateDateInvalid,
            if (keys.contains('rate')) 'rate': l10n.loanRateInvalid,
          };
        });
        if (_errors.isEmpty) showMessage(context, l10n.loanRateFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LoanSheetFrame(
      title: l10n.loanRateSheetTitle,
      subtitle: l10n.loanRateSheetHint,
      saveLabel: l10n.loanRateSave,
      saving: _saving,
      onSave: _save,
      children: [
        SegmentedButton<RateEntry>(
          key: const ValueKey('loan-rate-change-entry'),
          segments: [
            ButtonSegment(value: RateEntry.annual, label: Text(l10n.loanFormRateEntryAnnual)),
            ButtonSegment(value: RateEntry.perPeriod, label: Text(l10n.loanFormRateEntryPeriod)),
          ],
          selected: {_entry},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _entry = s.first),
        ),
        formGap,
        TextField(
          key: const ValueKey('loan-rate-change'),
          controller: _rate,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: _entry == RateEntry.annual ? l10n.loanFormRate : l10n.loanFormRatePeriod,
            suffixText: '%',
            errorText: _errors['rate'],
          ),
        ),
        formGap,
        DateField(
          value: LocalDates.parse(_effectiveOn),
          label: l10n.loanRateEffective,
          errorText: _errors['effectiveOn'],
          firstDate: LocalDates.parse(widget.loan.startOn),
          onChanged: (d) => setState(() => _effectiveOn = LocalDates.format(d)),
        ),
      ],
    );
  }
}
