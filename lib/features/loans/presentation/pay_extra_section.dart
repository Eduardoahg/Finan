import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';

/// "Abono a capital" of the pay sheet: the excess over the installment, the
/// replanning mode, the prepayment penalty (editable) and the interest saved
/// net of it. Saved together with the installment, in one step.
class PayExtraSection extends StatelessWidget {
  const PayExtraSection({
    super.key,
    required this.offeredMinor,
    required this.code,
    required this.currency,
    required this.mode,
    required this.onMode,
    required this.showModes,
    required this.penalty,
    required this.hasPenalty,
    required this.penaltyError,
    required this.onPenaltyChanged,
    required this.savingMinor,
    required this.netOfPenalty,
  });

  final int offeredMinor;
  final String code;
  final Currency currency;
  final ExtraPaymentMode mode;
  final ValueChanged<ExtraPaymentMode> onMode;

  /// Interest-only loans have no replanning mode to choose.
  final bool showModes;
  final TextEditingController penalty;
  final bool hasPenalty;
  final String? penaltyError;
  final ValueChanged<String> onPenaltyChanged;

  /// Interest saved by the selected mode, already net of the penalty.
  final int savingMinor;
  final bool netOfPenalty;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.loanPayExtraTitle),
        Row(
          children: [
            Expanded(child: Text(l10n.loanPayExtraAmount)),
            AmountText(offeredMinor, code, key: const ValueKey('loan-pay-extra-amount')),
          ],
        ),
        if (showModes) ...[
          const SizedBox(height: Insets.md),
          SegmentedButton<ExtraPaymentMode>(
            key: const ValueKey('loan-pay-extra-mode'),
            segments: [
              ButtonSegment(
                value: ExtraPaymentMode.reduceTerm,
                label: Text(l10n.loanExtraReduceTerm),
              ),
              ButtonSegment(
                value: ExtraPaymentMode.lowerInstallment,
                label: Text(l10n.loanExtraLowerInstallment),
              ),
            ],
            selected: {mode},
            showSelectedIcon: false,
            onSelectionChanged: (s) => onMode(s.first),
          ),
        ],
        if (hasPenalty) ...[
          const SizedBox(height: Insets.md),
          AmountField(
            key: const ValueKey('loan-pay-extra-penalty'),
            controller: penalty,
            currency: currency,
            label: l10n.loanExtraPenalty,
            helperText: l10n.loanExtraPenaltyHint,
            errorText: penaltyError,
            onChanged: onPenaltyChanged,
          ),
        ],
        const SizedBox(height: Insets.sm),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Insets.xs,
          children: [
            Text(netOfPenalty ? l10n.loanExtraSavingNet : l10n.loanExtraSaving),
            AmountText(
              savingMinor,
              code,
              key: const ValueKey('loan-pay-extra-saving'),
              textAlign: TextAlign.start,
            ),
          ],
        ),
        const SizedBox(height: Insets.md),
      ],
    );
  }
}
