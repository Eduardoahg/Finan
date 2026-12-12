import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import 'loan_labels.dart';
import 'loan_more_terms_state.dart';

/// Insurances charged with every installment (payable loans only).
class LoanInsuranceFields extends StatelessWidget {
  const LoanInsuranceFields({
    super.key,
    required this.rows,
    required this.currencyCode,
    required this.defaultOn,
    required this.enabled,
    required this.error,
    required this.onAdd,
    required this.onRemove,
    required this.onChanged,
  });

  final List<InsuranceInput> rows;
  final String currencyCode;

  /// Start date of a new row (the loan's start).
  final DateTime defaultOn;
  final bool enabled;
  final String? error;
  final VoidCallback onAdd;
  final ValueChanged<InsuranceInput> onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currency = Currency.tryParse(currencyCode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.loanInsuranceTitle),
        for (final (i, row) in rows.indexed) ...[
          Row(
            children: [
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey('insurance-$i-${row.kind.name}'),
                  child: DropdownButtonFormField<InsuranceKind>(
                    key: ValueKey('loan-insurance-kind-$i'),
                    initialValue: row.kind,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.loanInsuranceKind),
                    items: [
                      for (final k in InsuranceKind.values)
                        DropdownMenuItem(value: k, child: Text(l10n.insuranceKindLabel(k))),
                    ],
                    onChanged: enabled
                        ? (v) {
                            if (v == null) return;
                            row.kind = v;
                            onChanged();
                          }
                        : null,
                  ),
                ),
              ),
              IconButton(
                key: ValueKey('loan-insurance-remove-$i'),
                tooltip: l10n.loanInsuranceRemove,
                icon: const Icon(Icons.delete_outline),
                onPressed: enabled ? () => onRemove(row) : null,
              ),
            ],
          ),
          formGap,
          TextField(
            key: ValueKey('loan-insurance-label-$i'),
            controller: row.label,
            enabled: enabled,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.loanInsuranceLabel),
          ),
          formGap,
          AmountField(
            key: ValueKey('loan-insurance-amount-$i'),
            controller: row.amount,
            currency: currency,
            label: l10n.loanInsuranceAmount,
            enabled: enabled,
            onChanged: (_) => onChanged(),
          ),
          formGap,
          IgnorePointer(
            ignoring: !enabled,
            child: DateField(
              label: l10n.loanInsuranceFrom,
              value: row.effectiveOn,
              onChanged: (d) {
                row.effectiveOn = d;
                onChanged();
              },
            ),
          ),
          if (row.endsOn != null)
            Padding(
              padding: const EdgeInsets.only(top: Insets.sm),
              child: Text(l10n.loanInsuranceUntil(LocalDates.short(row.endsOn!))),
            ),
          const Divider(),
        ],
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Insets.sm),
            child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('loan-insurance-add'),
            onPressed: enabled ? onAdd : null,
            icon: const Icon(Icons.add),
            label: Text(l10n.loanInsuranceAdd),
          ),
        ),
      ],
    );
  }
}
