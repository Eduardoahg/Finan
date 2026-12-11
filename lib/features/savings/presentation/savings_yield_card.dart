import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../domain/savings_profile.dart';
import '../domain/withdrawal_lock.dart';
import '../providers.dart';
import 'cooperative_notice.dart';
import 'new_rate_sheet.dart';
import 'savings_labels.dart';

/// Account detail: current rate and its history, this month's estimate,
/// estimated vs. recorded interest of the last 6 months and "Registrar
/// interés real".
class SavingsYieldCard extends ConsumerWidget {
  const SavingsYieldCard({super.key, required this.account, required this.profile});

  final Account account;
  final SavingsProfile profile;

  /// Profiles whose entity credits interest only in some months: the real
  /// column is 0 in the others while the estimate is monthly.
  bool get _creditsOnlyOnClose =>
      profile.kind == SavingsKind.christmas ||
      profile.compounding == Compounding.quarterly ||
      profile.compounding == Compounding.annual ||
      profile.compounding == Compounding.atMaturity;

  /// Where recorded interest lands: the payout account of a certificate
  /// paying to another account, otherwise this account.
  String get _interestAccountId =>
      profile.kind == SavingsKind.certificate &&
          profile.payout == CertificatePayout.account &&
          profile.payoutAccountId != null
      ? profile.payoutAccountId!
      : account.id;

  Future<void> _registerInterest(BuildContext context, WidgetRef ref, int estimatedMinor) async {
    final result = await ref.read(savingsRepositoryProvider).interestCategoryId();
    if (!context.mounted) return;
    if (result is! Ok<String>) {
      showMessage(context, context.l10n.savingsInterestCategoryError);
      return;
    }
    final target = _interestAccountId;
    final targetCurrency = ref.read(accountsByIdProvider)[target]?.currencyCode;
    final draft = TransactionDraft(
      kind: TransactionKind.income,
      accountId: target,
      // The estimate is in this account's currency.
      amountMinor: targetCurrency == account.currencyCode ? estimatedMinor : 0,
      occurredAt: ref.read(clockProvider).now(),
      categoryId: result.value,
      description: context.l10n.savingsInterestDescription,
    );
    await context.push(
      Routes.newTransaction(kind: TransactionKind.income, accountId: target),
      extra: draft,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final today = LocalDates.format(ref.watch(clockProvider).now());
    final rates = ref.watch(savingsRatesProvider(account.id)).value ?? const <SavingsRate>[];
    final comparison = ref.watch(interestComparisonProvider(account.id));
    final isChristmas = profile.kind == SavingsKind.christmas;
    final christmas = isChristmas ? ref.watch(christmasCycleProvider(account.id)) : null;
    final monthEstimate = comparison == null || comparison.isEmpty
        ? 0
        : comparison.last.estimatedNetMinor;
    final current = rates.where((r) => r.effectiveOn.compareTo(today) <= 0).lastOrNull;
    final lock = switch (WithdrawalLock.reason(profile, today)) {
      LockedContributions() => l10n.savingsLockContributions,
      LockedProgrammed(:final until) => l10n.savingsLockProgrammed(SavingsFormat.date(until)),
      _ => null,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.savings_outlined, color: colors.savings),
                const SizedBox(width: Insets.sm),
                Expanded(child: Text(l10n.savingsYieldTitle, style: text.titleMedium)),
              ],
            ),
            const SizedBox(height: Insets.xs),
            Text(
              '${l10n.institutionLabel(profile.institution)} · ${l10n.kindLabel(profile.kind)}'
              ' · ${l10n.compoundingLabel(profile.compounding)}',
              style: text.bodySmall,
            ),
            if (profile.institution == SavingsInstitution.cooperative) ...[
              const SizedBox(height: Insets.sm),
              const CooperativeNotice(),
            ],
            if (lock != null) ...[
              const SizedBox(height: Insets.sm),
              Row(
                children: [
                  Icon(Icons.lock_outline, size: 18, color: colors.textSecondary),
                  const SizedBox(width: Insets.sm),
                  Expanded(child: Text(lock, style: text.bodySmall)),
                ],
              ),
            ],
            const SizedBox(height: Insets.lg),
            Wrap(
              spacing: Insets.xxl,
              runSpacing: Insets.md,
              children: [
                _Metric(
                  l10n.savingsCurrentRate,
                  Text(
                    l10n.savingsRatePerYear(SavingsFormat.percent(current?.rateBp ?? 0)),
                    style: AppTextStyles.amountMedium.copyWith(color: colors.textPrimary),
                  ),
                ),
                if (christmas != null)
                  _Metric(
                    l10n.savingsChristmasAccrued,
                    AmountText(
                      christmas.netMinor,
                      account.currencyCode,
                      textAlign: TextAlign.start,
                    ),
                    caption: l10n.savingsChristmasDeliver,
                  )
                else
                  _Metric(
                    l10n.savingsMonthEstimate,
                    AmountText(monthEstimate, account.currencyCode, textAlign: TextAlign.start),
                    caption: l10n.savingsNetOfWithholding(
                      SavingsFormat.percent(profile.withholdingBp),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Insets.lg),
            Text(l10n.savingsRateHistory, style: text.labelLarge),
            const SizedBox(height: Insets.xs),
            for (final r in rates.reversed)
              Padding(
                key: ValueKey('savings-rate-row-${r.id}'),
                padding: const EdgeInsets.symmetric(vertical: Insets.xs),
                child: Row(
                  children: [
                    Expanded(child: Text(l10n.savingsRateSince(SavingsFormat.date(r.effectiveOn)))),
                    Text(
                      SavingsFormat.percent(r.rateBp),
                      style: AppTextStyles.amountSmall.copyWith(color: colors.textPrimary),
                    ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => NewRateSheet.show(context, account.id),
                icon: const Icon(Icons.add),
                label: Text(l10n.savingsNewRate),
              ),
            ),
            const Divider(height: Insets.xl),
            Text(l10n.savingsComparisonTitle, style: text.labelLarge),
            const SizedBox(height: Insets.sm),
            _ComparisonRow(
              month: Text(l10n.savingsComparisonMonth, style: text.labelSmall),
              estimated: Text(
                l10n.savingsComparisonEstimated,
                style: text.labelSmall,
                textAlign: TextAlign.end,
              ),
              real: Text(
                l10n.savingsComparisonReal,
                style: text.labelSmall,
                textAlign: TextAlign.end,
              ),
            ),
            if (comparison == null)
              const Padding(
                padding: EdgeInsets.all(Insets.lg),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              for (final row in comparison)
                _ComparisonRow(
                  month: Text(SavingsFormat.month(row.month)),
                  estimated: AmountText(
                    row.estimatedNetMinor,
                    account.currencyCode,
                    style: AppTextStyles.amountSmall,
                  ),
                  real: AmountText(
                    row.realMinor,
                    account.currencyCode,
                    style: AppTextStyles.amountSmall,
                  ),
                ),
            if (_creditsOnlyOnClose) ...[
              const SizedBox(height: Insets.sm),
              Text(l10n.savingsComparisonClosingNote, style: text.bodySmall),
            ],
            const SizedBox(height: Insets.lg),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: () =>
                    _registerInterest(context, ref, christmas?.netMinor ?? monthEstimate),
                icon: const Icon(Icons.add),
                label: Text(l10n.savingsRegisterInterest),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, {this.caption});

  final String label;
  final Widget value;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: text.labelSmall),
        const SizedBox(height: Insets.xs),
        value,
        if (caption != null) Text(caption!, style: text.bodySmall),
      ],
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({required this.month, required this.estimated, required this.real});

  final Widget month;
  final Widget estimated;
  final Widget real;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Insets.xs),
    child: Row(
      children: [
        Expanded(flex: 3, child: month),
        Expanded(flex: 2, child: estimated),
        const SizedBox(width: Insets.md),
        Expanded(flex: 2, child: real),
      ],
    ),
  );
}
