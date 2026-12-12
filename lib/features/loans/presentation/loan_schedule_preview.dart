import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/amortization.dart';
import '../domain/loan_preview.dart';

/// Read-only schedule preview shown under the form. [rows] come from
/// `LoanPreview.compute`, computed when the inputs change.
class LoanSchedulePreview extends StatelessWidget {
  const LoanSchedulePreview({super.key, required this.rows, required this.currencyCode, this.cost});

  static const int visibleRows = 6;

  final List<PlannedInstallment> rows;
  final String currencyCode;

  /// What the borrower receives vs. pays in total (payable loans with a term).
  final ({int receivedMinor, int totalToPayMinor})? cost;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final shown = rows.take(visibleRows).toList();
    final withInsurance = rows.any((r) => r.insuranceMinor > 0);
    final cost = this.cost;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.loanPreviewTitle),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.md),
            child: rows.isEmpty
                ? Text(l10n.loanPreviewEmpty, style: text.bodyMedium)
                : Column(
                    children: [
                      if (withInsurance)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Insets.xs),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(l10n.loanPreviewInstallment, style: text.labelSmall),
                              ),
                              SizedBox(
                                width: 110,
                                child: Text(
                                  l10n.loanPreviewInsurance,
                                  style: text.labelSmall,
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ],
                          ),
                        ),
                      for (final r in shown)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: Insets.xs),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.loanPreviewRow(
                                    r.seq,
                                    LocalDates.short(LocalDates.parse(r.dueOn)),
                                  ),
                                ),
                              ),
                              AmountText(r.principalMinor + r.interestMinor, currencyCode),
                              if (withInsurance)
                                SizedBox(
                                  width: 110,
                                  child: AmountText(r.insuranceMinor, currencyCode),
                                ),
                            ],
                          ),
                        ),
                      if (rows.length > shown.length)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            l10n.loanPreviewMore(rows.length - shown.length),
                            style: text.bodySmall,
                          ),
                        ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(l10n.loanPreviewTotalInterest, style: text.labelLarge),
                          AmountText(
                            LoanPreview.totalInterest(rows),
                            currencyCode,
                            key: const ValueKey('loan-preview-interest'),
                          ),
                        ],
                      ),
                      if (cost != null) ...[
                        const SizedBox(height: Insets.xs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.loanPreviewReceived, style: text.labelLarge),
                            AmountText(
                              cost.receivedMinor,
                              currencyCode,
                              key: const ValueKey('loan-preview-received'),
                            ),
                          ],
                        ),
                        const SizedBox(height: Insets.xs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.loanPreviewTotalToPay, style: text.labelLarge),
                            AmountText(
                              cost.totalToPayMinor,
                              currencyCode,
                              key: const ValueKey('loan-preview-total'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
