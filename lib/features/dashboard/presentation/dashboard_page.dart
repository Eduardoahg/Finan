import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/shell.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/counting_amount.dart';
import '../../../core/widgets/entrance.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_visuals.dart';
import '../../accounts/providers.dart';
import '../../appearance/domain/appearance.dart';
import '../../appearance/providers.dart';
import '../../inbox/presentation/inbox_home_card.dart';
import '../../insights/presentation/insights_card.dart';
import '../../loans/domain/loan_due_alerts.dart';
import '../../loans/presentation/loan_alerts_card.dart';
import '../../recurring/presentation/upcoming_week_card.dart';
import '../../transactions/presentation/transaction_tile.dart';
import '../../transactions/presentation/transactions_page.dart';
import '../../transactions/providers.dart';
import '../../tutorial/domain/tutorial_step.dart';
import '../../tutorial/presentation/tutorial_target.dart';
import '../domain/net_worth.dart';
import '../providers.dart';
import 'dashboard_summaries.dart';
import 'missing_rates_notice.dart';
import 'month_flow_card.dart';
import 'recent_table_card.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  /// Sections of the main column on wide screens; the rest go beside it, but
  /// for the net worth, which is one of the summaries on top.
  static const _wide = {HomeSection.month, HomeSection.recent};

  /// Each one brings the space above it, so that an empty one takes none.
  static Widget _section(
    HomeSection section, {
    required int order,
    required bool first,
    bool wide = false,
  }) {
    final gap = first ? 0.0 : Insets.lg;
    Widget entrance(Widget child) => Entrance(order: order, child: child);
    Widget spaced(Widget child) => Padding(
      padding: EdgeInsets.only(top: gap),
      child: child,
    );
    return switch (section) {
      HomeSection.netWorth => spaced(_NetWorthCard(order: order)),
      HomeSection.month when wide => spaced(entrance(const MonthFlowCard())),
      HomeSection.recent when wide => spaced(entrance(const RecentTableCard())),
      HomeSection.month => spaced(entrance(const MonthSummaryCard())),
      HomeSection.byType => _ByTypeCard(order: order),
      HomeSection.inbox => entrance(InboxHomeCard(topGap: gap)),
      HomeSection.insights => entrance(const InsightsCard()),
      HomeSection.loanAlerts => entrance(const LoanAlertsCard()),
      HomeSection.cardPayments => entrance(const _UpcomingPaymentsCard()),
      HomeSection.week => entrance(const UpcomingWeekCard()),
      HomeSection.recent => entrance(const _RecentCard()),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < Breakpoints.medium;
    final wide = width >= Breakpoints.expanded;
    final hasAccounts = ref.watch(accountsProvider()).value?.isNotEmpty ?? true;

    final visible = ref.watch(appearanceSettingsProvider).visible;
    final customize = Padding(
      padding: const EdgeInsets.only(top: Insets.lg),
      child: Center(
        child: TextButton.icon(
          onPressed: () => context.push(Routes.appearance),
          icon: const Icon(Icons.tune, size: 18),
          label: Text(context.l10n.homeCustomize),
        ),
      ),
    );

    List<Widget> column(Iterable<HomeSection> sections) => [
      for (final (i, section) in sections.indexed)
        KeyedSubtree(
          key: ValueKey(section),
          child: _section(
            section,
            order: visible.indexOf(section),
            // On wide screens the summaries are above.
            first: i == 0 && !wide,
            wide: wide,
          ),
        ),
    ];

    final main = column(visible.where(_wide.contains));
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...column(visible.where((s) => !_wide.contains(s) && s != HomeSection.netWorth)),
        customize,
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.navHome),
        actions: [
          if (wide && hasAccounts)
            Padding(
              padding: const EdgeInsets.only(right: Insets.md),
              child: OutlinedButton.icon(
                onPressed: () {
                  StatefulNavigationShell.maybeOf(context)?.goBranch(1, initialLocation: true);
                  ref.read(transactionSearchRequestProvider.notifier).request();
                },
                icon: const Icon(Icons.search),
                label: Text(context.l10n.dashboardSearch),
              ),
            ),
          if (compact)
            const TutorialTarget(step: TutorialStep.privacy, child: PrivacyToggleButton()),
          if (!compact && hasAccounts)
            Padding(
              padding: const EdgeInsets.only(right: Insets.lg),
              child: TutorialTarget(
                step: TutorialStep.start,
                child: FilledButton.icon(
                  onPressed: () => context.push(Routes.newTransaction()),
                  icon: const Icon(Icons.add),
                  label: Text(context.l10n.actionNewTransaction),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: compact && hasAccounts
          ? TutorialTarget(
              step: TutorialStep.start,
              child: FloatingActionButton.extended(
                onPressed: () => context.push(Routes.newTransaction()),
                icon: const Icon(Icons.add),
                label: Text(context.l10n.actionNew),
              ),
            )
          : null,
      body: !hasAccounts
          ? EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: context.l10n.dashboardWelcomeTitle,
              message: context.l10n.dashboardWelcomeMessage,
              actionLabel: context.l10n.actionCreateAccount,
              onAction: () => context.push(Routes.newAccount),
              wrapAction: (button) => TutorialTarget(step: TutorialStep.start, child: button),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, 96),
              children: [
                ConstrainedContent(
                  maxWidth: 1180,
                  child: wide
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DashboardSummaries(visible: visible),
                            if (main.isEmpty)
                              side
                            else
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: main,
                                    ),
                                  ),
                                  const SizedBox(width: Insets.lg),
                                  Expanded(flex: 3, child: side),
                                ],
                              ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [...column(visible), customize],
                        ),
                ),
              ],
            ),
    );
  }
}

class _NetWorthCard extends ConsumerWidget {
  const _NetWorthCard({required this.order});

  final int order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(netWorthProvider);
    final text = Theme.of(context).textTheme;
    if (summary == null) return const SizedBox(height: 160);
    final base = summary.baseCurrency;

    // Comes in with its data, not before.
    return Entrance(
      order: order,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.dashboardNetWorth, style: text.labelSmall),
              const SizedBox(height: Insets.xs),
              CountingAmount(
                summary.netMinor,
                base,
                style: AppTextStyles.amountHero,
                textAlign: TextAlign.start,
              ),
              const SizedBox(height: Insets.lg),
              Wrap(
                spacing: Insets.xxl,
                runSpacing: Insets.md,
                children: [
                  _Metric(
                    context.l10n.dashboardAssets,
                    CountingAmount(summary.assetsMinor, base, textAlign: TextAlign.start),
                  ),
                  _Metric(
                    context.l10n.dashboardLiabilities,
                    CountingAmount(
                      summary.liabilitiesMinor.abs(),
                      base,
                      textAlign: TextAlign.start,
                    ),
                  ),
                ],
              ),
              if (summary.missingRates.isNotEmpty) ...[
                const SizedBox(height: Insets.lg),
                MissingRatesNotice(currencies: summary.missingRates),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ByTypeCard extends ConsumerWidget {
  const _ByTypeCard({required this.order});

  final int order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(netWorthProvider);
    final colors = context.finanColors;
    if (summary == null || summary.byType.isEmpty) return const SizedBox.shrink();
    final types = AccountType.values.where(summary.byType.containsKey).toList();
    // Comes in with its data, not before.
    return Entrance(
      order: order,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(context.l10n.dashboardByType(summary.baseCurrency)),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < types.length; i++) ...[
                  if (i > 0) const Divider(indent: 56),
                  ListTile(
                    leading: Icon(accountTypeIcon(types[i]), color: colors.textSecondary),
                    title: Text(types[i].groupLabel),
                    trailing: AmountText(summary.byType[types[i]]!, summary.baseCurrency),
                    // Accounts never lists the accounts of loans.
                    onTap: () => types[i].isLoan
                        ? context.push(Routes.loans)
                        : StatefulNavigationShell.maybeOf(context)?.goBranch(2),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingPaymentsCard extends ConsumerWidget {
  const _UpcomingPaymentsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payments = ref.watch(upcomingPaymentsProvider);
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    if (payments.isEmpty) return const SizedBox.shrink();

    String when(UpcomingPayment p) => switch (p.daysLeft) {
      < 0 => context.l10n.loanAlertOverdue,
      0 => context.l10n.dueToday,
      1 => context.l10n.dueTomorrow,
      _ => context.l10n.dueInDays(p.daysLeft, LocalDates.short(p.dueOn)),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(context.l10n.dashboardUpcomingPayments),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < payments.length; i++) ...[
                if (i > 0) const Divider(indent: 56),
                ListTile(
                  leading: Icon(
                    payments[i].daysLeft <= LoanDueAlerts.alertDays
                        ? Icons.event_busy_outlined
                        : Icons.event_outlined,
                    color: payments[i].daysLeft <= LoanDueAlerts.alertDays
                        ? colors.warning
                        : colors.textSecondary,
                  ),
                  title: Text(payments[i].card.account.name),
                  subtitle: Text(
                    when(payments[i]),
                    style: payments[i].daysLeft <= LoanDueAlerts.alertDays
                        ? text.bodySmall?.copyWith(color: colors.warning)
                        : null,
                  ),
                  trailing: AmountText(payments[i].dueMinor, payments[i].card.account.currencyCode),
                  onTap: () => context.push(Routes.account(payments[i].card.account.id)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentCard extends ConsumerWidget {
  const _RecentCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = (ref.watch(transactionsProvider).value ?? const []).take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          context.l10n.dashboardRecent,
          trailing: TextButton(
            onPressed: () => StatefulNavigationShell.maybeOf(context)?.goBranch(1),
            child: Text(context.l10n.actionSeeAll),
          ),
        ),
        if (recent.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Insets.xl),
              child: Text(context.l10n.dashboardNoTransactions, textAlign: TextAlign.center),
            ),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < recent.length; i++) ...[
                  if (i > 0) const Divider(indent: 72),
                  TransactionTile(entry: recent[i]),
                ],
              ],
            ),
          ),
      ],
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
