import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/privacy/privacy_mode.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../features/inbox/providers.dart';
import '../features/sync/presentation/sync_status_tile.dart';
import '../features/sync/providers.dart';
import '../features/tutorial/domain/tutorial_step.dart';
import '../features/tutorial/presentation/tutorial_target.dart';
import '../l10n/l10n.dart';
import 'router.dart';

/// One section of the main navigation.
class Destination {
  const Destination(this.branch, this.label, this.icon, this.selectedIcon, {this.step, this.route});

  /// Tab that holds it.
  final int branch;
  final String Function(AppLocalizations) label;
  final IconData icon;
  final IconData selectedIcon;

  /// Page of the tab that it opens; null for its start page.
  final String? route;

  /// Tutorial step that points here.
  final TutorialStep? step;

  Widget mark(Widget child, [EdgeInsets margin = EdgeInsets.zero]) =>
      step == null ? child : TutorialTarget(step: step!, margin: margin, child: child);
}

/// Bottom bar and rail.
final destinations = [
  Destination(0, (l) => l.navHome, Icons.home_outlined, Icons.home),
  Destination(
    1,
    (l) => l.navTransactions,
    Icons.receipt_long_outlined,
    Icons.receipt_long,
    step: TutorialStep.transactions,
  ),
  Destination(
    2,
    (l) => l.navAccounts,
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet,
    step: TutorialStep.accounts,
  ),
  Destination(
    3,
    (l) => l.navReports,
    Icons.insights_outlined,
    Icons.insights,
    step: TutorialStep.reports,
  ),
  Destination(4, (l) => l.navMore, Icons.tune_outlined, Icons.tune),
];

/// Sidebar: also the plans people look at often. Everything else stays in Más.
final wideDestinations = [
  ...destinations.take(4),
  Destination(
    _moreBranch,
    (l) => l.loansTitle,
    Icons.handshake_outlined,
    Icons.handshake,
    route: Routes.loans,
  ),
  Destination(
    _moreBranch,
    (l) => l.goalsTitle,
    Icons.flag_outlined,
    Icons.flag,
    route: Routes.goals,
  ),
  destinations.last,
];

const _moreBranch = 4;

/// What the selection mark of the rail adds around its icon.
const _railIndicator = EdgeInsets.symmetric(horizontal: Insets.lg, vertical: Insets.xs);

/// Navigation beside the content: a rail of icons, or the sidebar when
/// [extended].
class Sidebar extends ConsumerWidget {
  const Sidebar({
    super.key,
    required this.extended,
    required this.branch,
    required this.path,
    required this.onBranch,
  });

  final bool extended;

  /// Tab on show.
  final int branch;

  /// Address of the screen on show.
  final String path;

  /// Shows a tab at its start page.
  final ValueChanged<int> onBranch;

  static const _width = 232.0;

  bool _shows(Destination d) => switch (d.route) {
    final route? => path == route || path.startsWith('$route/'),
    null => false,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = extended ? wideDestinations : destinations;
    final byRoute = shown.indexWhere(_shows);
    final pending = extended ? ref.watch(pendingCountProvider).value ?? 0 : 0;

    Widget label(Destination d) {
      final text = Text(d.label(context.l10n));
      if (d != destinations.last || pending == 0) return text;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          text,
          const SizedBox(width: Insets.sm),
          Badge.count(count: pending),
        ],
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: context.finanColors.outline)),
      ),
      child: NavigationRail(
        extended: extended,
        minExtendedWidth: _width,
        selectedIndex: byRoute >= 0
            ? byRoute
            : shown.indexWhere((d) => d.branch == branch && d.route == null),
        onDestinationSelected: (i) => switch (shown[i].route) {
          final route? => context.go(route),
          null => onBranch(shown[i].branch),
        },
        labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
        leading: Padding(
          padding: const EdgeInsets.fromLTRB(Insets.sm, Insets.lg, Insets.sm, Insets.xl),
          child: _Brand(extended: extended),
        ),
        // A low window has no room for every destination.
        scrollable: true,
        trailingAtBottom: true,
        trailing: _Bottom(extended: extended),
        destinations: [
          for (final d in shown)
            NavigationRailDestination(
              icon: d.mark(Icon(d.icon), _railIndicator),
              selectedIcon: d.mark(Icon(d.selectedIcon), _railIndicator),
              label: d.mark(label(d)),
            ),
        ],
      ),
    );
  }
}

/// Always in view: hide the amounts and, in the sidebar, the state of the sync.
class _Bottom extends ConsumerWidget {
  const _Bottom({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(privacyModeProvider);
    final action = hidden ? context.l10n.privacyShow : context.l10n.privacyHide;
    final icon = Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined);
    final toggle = ref.read(privacyModeProvider.notifier).toggle;
    if (!extended) {
      return Padding(
        padding: const EdgeInsets.only(bottom: Insets.lg),
        child: TutorialTarget(
          step: TutorialStep.privacy,
          child: IconButton(tooltip: action, onPressed: toggle, icon: icon),
        ),
      );
    }
    return SizedBox(
      width: Sidebar._width,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Insets.md, Insets.sm, Insets.md, Insets.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            TutorialTarget(
              step: TutorialStep.privacy,
              child: TextButton.icon(onPressed: toggle, icon: icon, label: Text(action)),
            ),
            if (ref.watch(syncSchedulerProvider) != null) const SyncStatusTile(compact: true),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.extended});
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    final mark = Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.accent,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Text(
        'F',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
    );
    if (!extended) return mark;
    return SizedBox(
      width: 200,
      child: Row(
        children: [
          mark,
          const SizedBox(width: Insets.md),
          Text('Finan', style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
