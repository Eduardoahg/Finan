import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';

/// Savings pledged as loan collateral: committed amount, what is still
/// available and the loans it backs. Nothing when the account is not pledged.
class GuaranteeSummary extends ConsumerWidget {
  const GuaranteeSummary({
    super.key,
    required this.accountId,
    required this.currencyCode,
    required this.balanceMinor,
    this.padding = EdgeInsets.zero,
  });

  final String accountId;
  final String currencyCode;
  final int balanceMinor;

  /// Space around the card, only when it shows.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final committed = ref.watch(committedByAccountProvider).value?[accountId];
    if (committed == null) return const SizedBox.shrink();
    final names = ref.watch(guaranteeLoanNamesProvider(accountId));
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: padding,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.account_balance_outlined, color: colors.warning),
                  const SizedBox(width: Insets.sm),
                  Expanded(
                    child: names.isEmpty
                        ? const SizedBox.shrink()
                        : Text(l10n.guaranteeOfLoans(names.join(', ')), style: text.bodyMedium),
                  ),
                ],
              ),
              const SizedBox(height: Insets.md),
              Wrap(
                spacing: Insets.xxl,
                runSpacing: Insets.md,
                children: [
                  _Metric(
                    l10n.guaranteeCommitted,
                    AmountText(
                      committed,
                      currencyCode,
                      style: AppTextStyles.amountSmall,
                      textAlign: TextAlign.start,
                    ),
                  ),
                  _Metric(
                    l10n.guaranteeAvailable,
                    AmountText(
                      balanceMinor - committed,
                      currencyCode,
                      style: AppTextStyles.amountSmall,
                      textAlign: TextAlign.start,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelSmall),
      const SizedBox(height: Insets.xs),
      value,
    ],
  );
}
