import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import 'loan_labels.dart';

/// Financial terms of the loan form. All of them are disabled while
/// [locked] (the loan already has installment/extra/write-off payments).
class LoanTermsFields extends StatelessWidget {
  const LoanTermsFields({
    super.key,
    required this.locked,
    required this.errors,
    required this.currencyCode,
    required this.onCurrency,
    required this.principal,
    required this.rate,
    required this.rateEntry,
    required this.onRateEntry,
    required this.term,
    required this.intervalDays,
    required this.openEnded,
    required this.onOpenEnded,
    required this.method,
    required this.onMethod,
    required this.frequency,
    required this.onFrequency,
    required this.startOn,
    required this.onStartOn,
    required this.firstDueOn,
    required this.onFirstDueOn,
    required this.onChanged,
  });

  final bool locked;
  final Map<String, String> errors;
  final String currencyCode;
  final ValueChanged<String> onCurrency;
  final TextEditingController principal;
  final TextEditingController rate;
  final RateEntry rateEntry;
  final ValueChanged<RateEntry> onRateEntry;
  final TextEditingController term;
  final TextEditingController intervalDays;
  final bool openEnded;
  final ValueChanged<bool> onOpenEnded;
  final InterestMethod method;
  final ValueChanged<InterestMethod> onMethod;
  final LoanFrequency frequency;
  final ValueChanged<LoanFrequency> onFrequency;
  final DateTime startOn;
  final ValueChanged<DateTime> onStartOn;
  final DateTime firstDueOn;
  final ValueChanged<DateTime> onFirstDueOn;

  /// Called after any text edit so the preview refreshes.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final enabled = !locked;
    final currency = Currency.tryParse(currencyCode);

    Widget numberField(String key, TextEditingController c, String label, String? error) =>
        TextField(
          key: ValueKey(key),
          controller: c,
          enabled: enabled,
          keyboardType: TextInputType.number,
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(labelText: label, errorText: error),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('loan-currency-$currencyCode'),
          initialValue: currencyCode,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.loanFormCurrency,
            errorText: errors['currency'],
          ),
          items: [
            for (final c in Currency.all)
              DropdownMenuItem(
                value: c.code,
                child: Text('${c.code} · ${c.name}', overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: enabled ? (v) => v == null ? null : onCurrency(v) : null,
        ),
        formGap,
        AmountField(
          key: const ValueKey('loan-principal'),
          controller: principal,
          currency: currency,
          label: l10n.loanFormPrincipal,
          errorText: errors['principal'],
          enabled: enabled,
          onChanged: (_) => onChanged(),
        ),
        formGap,
        SegmentedButton<RateEntry>(
          key: const ValueKey('loan-rate-entry'),
          segments: [
            ButtonSegment(value: RateEntry.annual, label: Text(l10n.loanFormRateEntryAnnual)),
            ButtonSegment(value: RateEntry.perPeriod, label: Text(l10n.loanFormRateEntryPeriod)),
          ],
          selected: {rateEntry},
          showSelectedIcon: false,
          onSelectionChanged: enabled ? (s) => onRateEntry(s.first) : null,
        ),
        formGap,
        TextField(
          key: const ValueKey('loan-rate'),
          controller: rate,
          enabled: enabled,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            labelText: rateEntry == RateEntry.annual ? l10n.loanFormRate : l10n.loanFormRatePeriod,
            suffixText: '%',
            errorText: errors['rate'],
          ),
        ),
        SwitchListTile(
          key: const ValueKey('loan-open-ended'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.loanFormOpenEnded),
          subtitle: Text(l10n.loanFormOpenEndedHint),
          value: openEnded,
          onChanged: enabled ? onOpenEnded : null,
        ),
        if (!openEnded) ...[
          DropdownButtonFormField<InterestMethod>(
            key: const ValueKey('loan-method'),
            initialValue: method,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.loanFormMethod,
              errorText: errors['method'],
            ),
            items: [
              for (final m in InterestMethod.values)
                DropdownMenuItem(value: m, child: Text(l10n.methodLabel(m))),
            ],
            onChanged: enabled ? (v) => v == null ? null : onMethod(v) : null,
          ),
          formGap,
          if (method == InterestMethod.interestOnly)
            Padding(
              key: const ValueKey('loan-interest-only-notice'),
              padding: const EdgeInsets.only(bottom: Insets.lg),
              child: Text(l10n.loanFormInterestOnlyNotice),
            )
          else ...[
            numberField('loan-term', term, l10n.loanFormTerm, errors['term']),
            formGap,
          ],
        ],
        DropdownButtonFormField<LoanFrequency>(
          key: const ValueKey('loan-frequency'),
          initialValue: frequency,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.loanFormFrequency),
          items: [
            for (final f in LoanFrequency.values)
              DropdownMenuItem(value: f, child: Text(l10n.frequencyLabel(f))),
          ],
          onChanged: enabled ? (v) => v == null ? null : onFrequency(v) : null,
        ),
        if (frequency == LoanFrequency.custom) ...[
          formGap,
          numberField(
            'loan-interval',
            intervalDays,
            l10n.loanFormIntervalDays,
            errors['intervalDays'],
          ),
        ],
        formGap,
        IgnorePointer(
          ignoring: !enabled,
          child: DateField(label: l10n.loanFormStartOn, value: startOn, onChanged: onStartOn),
        ),
        if (!openEnded) ...[
          formGap,
          IgnorePointer(
            ignoring: !enabled,
            child: DateField(
              label: l10n.loanFormFirstDueOn,
              value: firstDueOn,
              errorText: errors['firstDueOn'],
              onChanged: onFirstDueOn,
            ),
          ),
        ],
      ],
    );
  }
}
