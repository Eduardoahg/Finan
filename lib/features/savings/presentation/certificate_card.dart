import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers.dart';
import '../domain/savings_profile.dart';
import '../providers.dart';
import 'savings_labels.dart';

/// Certificate details for the term in effect: maturity, days left, gross,
/// withholding and net at maturity, and "if you cancel today".
class CertificateCard extends ConsumerWidget {
  const CertificateCard({super.key, required this.account, required this.profile});

  final Account account;
  final SavingsProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final summary = ref.watch(certificateSummaryProvider(account.id));
    final startOn = profile.startOn;
    // The summary is null while its inputs load, when one of them failed
    // and when the profile cannot be computed (missing start or term): only
    // the first spins; the others show the unavailable state.
    final inputs = startOn == null
        ? const <AsyncValue<Object?>>[]
        : [
            ref.watch(savingsRatesProvider(account.id)),
            ref.watch(savingsActivityProvider(account.id, startOn)),
          ];
    final loading =
        summary == null && !inputs.any((v) => v.hasError) && inputs.any((v) => v.isLoading);
    final code = account.currencyCode;
    final payoutId = profile.payout == CertificatePayout.account ? profile.payoutAccountId : null;
    final payoutName = payoutId == null ? null : ref.watch(accountsByIdProvider)[payoutId]?.name;

    Widget row(String label, Widget value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.bodyMedium)),
          const SizedBox(width: Insets.md),
          Flexible(child: value),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: summary == null
            ? (loading
                  ? const Center(child: CircularProgressIndicator())
                  : Row(
                      children: [
                        Icon(Icons.error_outline, color: colors.warning),
                        const SizedBox(width: Insets.sm),
                        Expanded(child: Text(l10n.certificateUnavailable)),
                      ],
                    ))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.workspace_premium_outlined, color: colors.savings),
                      const SizedBox(width: Insets.sm),
                      Expanded(child: Text(l10n.certificateTitle, style: text.titleMedium)),
                    ],
                  ),
                  if (summary.renewed) ...[
                    const SizedBox(height: Insets.xs),
                    Text(
                      l10n.certificateRenewed(SavingsFormat.date(summary.termStart)),
                      style: text.bodySmall,
                    ),
                  ],
                  const SizedBox(height: Insets.md),
                  row(l10n.certificateMaturity, Text(SavingsFormat.date(summary.maturityOn))),
                  Row(
                    children: [
                      Icon(
                        summary.daysLeft > 0 ? Icons.schedule : Icons.event_available_outlined,
                        size: 18,
                        color: summary.daysLeft > 0 ? colors.textSecondary : colors.warning,
                      ),
                      const SizedBox(width: Insets.sm),
                      Expanded(
                        child: Text(
                          summary.matured
                              ? l10n.certificateMatured
                              : l10n.certificateDaysLeft(summary.daysLeft),
                          style: text.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: Insets.xl),
                  row(l10n.certificatePrincipal, AmountText(summary.principalMinor, code)),
                  row(l10n.certificateGross, AmountText(summary.atMaturity.grossMinor, code)),
                  row(
                    '${l10n.certificateWithholding} (${SavingsFormat.percent(profile.withholdingBp)})',
                    AmountText(summary.atMaturity.withholdingMinor, code, tone: AmountTone.expense),
                  ),
                  row(
                    l10n.certificateNet,
                    AmountText(summary.atMaturity.netMinor, code, tone: AmountTone.income),
                  ),
                  Text(
                    payoutName != null
                        ? l10n.certificatePayTo(payoutName)
                        : l10n.certificateReinvest,
                    style: text.bodySmall,
                  ),
                  // A matured certificate (no auto-renew) has nothing to cancel.
                  if (!summary.matured) ...[
                    const Divider(height: Insets.xl),
                    row(
                      l10n.certificateCancelToday,
                      AmountText(summary.cancelNetMinor, code, tone: AmountTone.income),
                    ),
                    Text(
                      l10n.certificateCancelHint(
                        SavingsFormat.percent(profile.earlyPenaltyBp ?? 0),
                      ),
                      style: text.bodySmall,
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
