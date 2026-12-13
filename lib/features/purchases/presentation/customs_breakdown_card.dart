import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../domain/customs_estimate.dart';

/// Live breakdown of a customs estimate: CIF, taxes yes/no with the
/// threshold, duty, ITBIS, courier and total.
class CustomsBreakdownCard extends StatelessWidget {
  const CustomsBreakdownCard({
    super.key,
    required this.estimate,
    required this.thresholdUsdMinor,
    required this.baseCurrency,
  });

  final CustomsEstimate estimate;
  final int thresholdUsdMinor;
  final String baseCurrency;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final taxable = estimate.taxable;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.calcBreakdown, style: text.titleMedium),
            const SizedBox(height: Insets.md),
            _Line(l10n.calcCif, estimate.cifUsdMinor, 'USD'),
            _Line(l10n.calcThreshold, thresholdUsdMinor, 'USD'),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Insets.xs),
              child: Row(
                children: [
                  Icon(
                    taxable ? Icons.receipt_long_outlined : Icons.check_circle_outline,
                    size: 18,
                    color: taxable ? colors.warning : colors.income,
                  ),
                  const SizedBox(width: Insets.sm),
                  Text(taxable ? l10n.calcTaxesApply : l10n.calcTaxesNone, style: text.titleSmall),
                ],
              ),
            ),
            if (taxable) ...[
              _Line(l10n.calcDutyLine, estimate.dutyUsdMinor, 'USD'),
              _Line(l10n.calcItbisLine, estimate.itbisUsdMinor, 'USD'),
            ],
            const Divider(height: Insets.xl),
            _Line(l10n.calcLineProduct, estimate.productMinor, baseCurrency),
            _Line(l10n.calcLineCourier(estimate.chargedLb), estimate.courierMinor, baseCurrency),
            _Line(l10n.calcLineTaxes, estimate.taxesMinor, baseCurrency),
            const Divider(height: Insets.xl),
            _Line(l10n.calcLineTotal, estimate.totalMinor, baseCurrency, bold: true),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.minor, this.currency, {this.bold = false});

  final String label;
  final int minor;
  final String currency;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: bold ? text.titleSmall : text.bodyMedium)),
          AmountText(minor, currency),
        ],
      ),
    );
  }
}
