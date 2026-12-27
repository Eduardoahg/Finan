import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../domain/loan.dart';
import 'loan_insurance_fields.dart';
import 'loan_labels.dart';
import 'loan_more_terms_state.dart';

/// Collapsible "Más condiciones": insurances, closing cost, late fee,
/// prepayment penalty and collateral. Insurances, closing cost and savings
/// collateral only exist on payable loans.
class LoanMoreTermsSection extends StatelessWidget {
  const LoanMoreTermsSection({
    super.key,
    required this.state,
    required this.payable,
    required this.termsLocked,
    required this.closingLocked,
    required this.currencyCode,
    required this.startOn,
    required this.savingsAccounts,
    required this.errors,
    required this.onChanged,
  });

  final LoanMoreTermsState state;
  final bool payable;

  /// Insurances are locked once the loan has payments.
  final bool termsLocked;

  /// The closing cost is recorded when the loan is created and stays.
  final bool closingLocked;
  final String currencyCode;
  final DateTime startOn;
  final List<Account> savingsAccounts;
  final Map<String, String> errors;

  /// Rebuild and refresh the preview after a change.
  final VoidCallback onChanged;

  /// Error keys that live inside this section.
  static const errorKeys = [
    'closingCost',
    'lateFee',
    'lateGrace',
    'prepayPenalty',
    'prepayMonths',
    'collateralNote',
    'insurances',
    'guarantees',
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currency = Currency.tryParse(currencyCode);
    final s = state;

    Widget number(String key, TextEditingController c, String label, String? error) => TextField(
      key: ValueKey(key),
      controller: c,
      keyboardType: TextInputType.number,
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(labelText: label, errorText: error),
    );

    Widget percent(
      String key,
      TextEditingController c,
      String label,
      String? error,
      VoidCallback changed, {
      bool enabled = true,
    }) => TextField(
      key: ValueKey(key),
      controller: c,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => changed(),
      decoration: InputDecoration(labelText: label, suffixText: '%', errorText: error),
    );

    final kinds = [
      for (final k in CollateralKind.values)
        if (payable || k != CollateralKind.savings) k,
    ];

    return ExpansionTile(
      // Keyed by the error flag so a rejected save opens the section.
      key: ValueKey('loan-more-terms-${errors.keys.any(errorKeys.contains)}'),
      initiallyExpanded: s.hasValues || errors.keys.any(errorKeys.contains),
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(l10n.loanMoreTitle),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (payable) ...[
          LoanInsuranceFields(
            rows: s.insurances,
            currencyCode: currencyCode,
            defaultOn: startOn,
            enabled: !termsLocked,
            error: errors['insurances'],
            onAdd: () {
              s.insurances.add(InsuranceInput(effectiveOn: startOn));
              onChanged();
            },
            onRemove: (row) {
              s.insurances.remove(row);
              row.dispose();
              onChanged();
            },
            onChanged: onChanged,
          ),
          SectionLabel(l10n.loanClosingTitle),
          AmountField(
            key: const ValueKey('loan-closing-amount'),
            controller: s.closingAmount,
            currency: currency,
            label: l10n.loanClosingAmount,
            helperText: l10n.loanClosingHint,
            errorText: errors['closingCost'],
            enabled: !closingLocked,
            onChanged: (_) {
              s.clearClosingHelper();
              onChanged();
            },
          ),
          formGap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: percent(
                  'loan-closing-percent',
                  s.closingPercent,
                  l10n.loanClosingPercent,
                  null,
                  onChanged,
                  enabled: !closingLocked,
                ),
              ),
              const SizedBox(width: Insets.sm),
              Expanded(
                child: AmountField(
                  key: const ValueKey('loan-closing-min'),
                  controller: s.closingMin,
                  currency: currency,
                  label: l10n.loanClosingMin,
                  enabled: !closingLocked,
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: Insets.sm),
              Expanded(
                child: AmountField(
                  key: const ValueKey('loan-closing-max'),
                  controller: s.closingMax,
                  currency: currency,
                  label: l10n.loanClosingMax,
                  enabled: !closingLocked,
                  onChanged: (_) => onChanged(),
                ),
              ),
            ],
          ),
        ],
        SectionLabel(l10n.loanLateTitle),
        KeyedSubtree(
          key: ValueKey('late-${s.lateKind.name}'),
          child: DropdownButtonFormField<LateFeeKind>(
            key: const ValueKey('loan-late-kind'),
            initialValue: s.lateKind,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.loanLateKind),
            items: [
              for (final k in LateFeeKind.values)
                DropdownMenuItem(value: k, child: Text(l10n.lateFeeKindLabel(k))),
            ],
            onChanged: (v) {
              if (v == null) return;
              s.lateKind = v;
              s.lateValue.clear();
              onChanged();
            },
          ),
        ),
        if (s.lateKind == LateFeeKind.percent) ...[
          formGap,
          percent(
            'loan-late-value',
            s.lateValue,
            l10n.loanLateValuePercent,
            errors['lateFee'],
            onChanged,
          ),
        ],
        if (s.lateKind == LateFeeKind.fixed) ...[
          formGap,
          AmountField(
            key: const ValueKey('loan-late-value'),
            controller: s.lateValue,
            currency: currency,
            label: l10n.loanLateValueFixed,
            errorText: errors['lateFee'],
            onChanged: (_) => onChanged(),
          ),
        ],
        formGap,
        number('loan-late-grace', s.lateGrace, l10n.loanLateGrace, errors['lateGrace']),
        SectionLabel(l10n.loanPrepayTitle),
        percent(
          'loan-prepay-percent',
          s.prepayPercent,
          l10n.loanPrepayPercent,
          errors['prepayPenalty'],
          onChanged,
        ),
        formGap,
        TextField(
          key: const ValueKey('loan-prepay-months'),
          controller: s.prepayMonths,
          keyboardType: TextInputType.number,
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            labelText: l10n.loanPrepayMonths,
            helperText: l10n.loanPrepayMonthsHint,
            errorText: errors['prepayMonths'],
          ),
        ),
        SectionLabel(l10n.loanCollateralTitle),
        KeyedSubtree(
          key: ValueKey('collateral-${s.collateralKind.name}-$payable'),
          child: DropdownButtonFormField<CollateralKind>(
            key: const ValueKey('loan-collateral-kind'),
            initialValue: kinds.contains(s.collateralKind) ? s.collateralKind : CollateralKind.none,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.loanCollateralKind),
            items: [
              for (final k in kinds)
                DropdownMenuItem(value: k, child: Text(l10n.collateralLabel(k))),
            ],
            onChanged: (v) {
              if (v == null) return;
              s.collateralKind = v;
              if (v == CollateralKind.savings && s.guarantees.isEmpty) {
                s.guarantees.add(GuaranteeInput());
              }
              onChanged();
            },
          ),
        ),
        if (s.collateralKind != CollateralKind.none) ...[
          formGap,
          TextField(
            key: const ValueKey('loan-collateral-note'),
            controller: s.collateralNote,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.loanCollateralNote,
              errorText: errors['collateralNote'],
              counterText: '',
            ),
          ),
        ],
        if (payable && s.collateralKind == CollateralKind.savings) ..._guarantees(context),
      ],
    );
  }

  List<Widget> _guarantees(BuildContext context) {
    final l10n = context.l10n;
    final s = state;
    return [
      formGap,
      if (savingsAccounts.isEmpty)
        Text(l10n.loanGuaranteeNoAccounts, style: Theme.of(context).textTheme.bodyMedium),
      for (final (i, row) in s.guarantees.indexed) ...[
        Row(
          children: [
            Expanded(
              child: KeyedSubtree(
                key: ValueKey('guarantee-$i-${row.accountId}'),
                child: DropdownButtonFormField<String>(
                  key: ValueKey('loan-guarantee-account-$i'),
                  initialValue: savingsAccounts.any((a) => a.id == row.accountId)
                      ? row.accountId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.loanGuaranteeAccount,
                    errorText: i == 0 ? errors['guarantees'] : null,
                  ),
                  items: [
                    for (final a in savingsAccounts)
                      DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          '${a.name} · ${a.currencyCode}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    row.accountId = v;
                    onChanged();
                  },
                ),
              ),
            ),
            if (s.guarantees.length > 1)
              IconButton(
                key: ValueKey('loan-guarantee-remove-$i'),
                tooltip: l10n.loanGuaranteeRemove,
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  s.guarantees.remove(row);
                  row.dispose();
                  onChanged();
                },
              ),
          ],
        ),
        formGap,
        AmountField(
          key: ValueKey('loan-guarantee-amount-$i'),
          controller: row.amount,
          currency: Currency.tryParse(
            savingsAccounts.where((a) => a.id == row.accountId).firstOrNull?.currencyCode ??
                currencyCode,
          ),
          label: l10n.loanGuaranteeAmount,
          onChanged: (_) => onChanged(),
        ),
        formGap,
      ],
      if (savingsAccounts.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('loan-guarantee-add'),
            onPressed: () {
              s.guarantees.add(GuaranteeInput());
              onChanged();
            },
            icon: const Icon(Icons.add),
            label: Text(l10n.loanGuaranteeAdd),
          ),
        ),
    ];
  }
}
