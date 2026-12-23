import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/privacy/privacy_mode.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../features/transactions/providers.dart';
import '../l10n/l10n.dart';
import 'router.dart';

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);
  final String Function(AppLocalizations) label;
  final IconData icon;
  final IconData selectedIcon;
}

final _destinations = [
  _Destination((l) => l.navHome, Icons.home_outlined, Icons.home),
  _Destination((l) => l.navTransactions, Icons.receipt_long_outlined, Icons.receipt_long),
  _Destination(
    (l) => l.navAccounts,
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet,
  ),
  _Destination((l) => l.navReports, Icons.insights_outlined, Icons.insights),
  _Destination((l) => l.navMore, Icons.tune_outlined, Icons.tune),
];

/// Position of Movimientos in [_destinations].
const _transactionsIndex = 1;

/// Adaptive navigation: bottom bar (< 600), rail (600–1023), extended
/// sidebar (≥ 1024).
class AdaptiveShell extends ConsumerWidget {
  const AdaptiveShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  // Every tab opens at its start page; leaving and returning to the app keeps
  // the current screen (that is the OS, not the shell).
  void _go(int index) => shell.goBranch(index, initialLocation: true);

  /// `/` opens Movimientos with the search box focused. It reads the typed
  /// character, not the key: on a Spanish keyboard `/` is Shift+7. While the
  /// user types in a field, `/` is text.
  KeyEventResult _onKey(WidgetRef ref, KeyEvent event) {
    if (event is! KeyDownEvent || event.character != '/') return KeyEventResult.ignored;
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused?.findAncestorWidgetOfExactType<EditableText>() != null) {
      return KeyEventResult.ignored;
    }
    _go(_transactionsIndex);
    ref.read(transactionSearchRequestProvider.notifier).request();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
          context.push(Routes.newTransaction()),
    },
    child: Focus(
      autofocus: true,
      onKeyEvent: (_, event) => _onKey(ref, event),
      child: _layout(context, ref),
    ),
  );

  Widget _layout(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final colors = context.finanColors;

    if (width < Breakpoints.medium) {
      // No outer Scaffold: each page's Scaffold stays the root one, so
      // snackbars lift that page's FAB instead of covering it.
      return Material(
        color: colors.background,
        child: Column(
          children: [
            Expanded(child: shell),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.outline)),
              ),
              child: NavigationBar(
                selectedIndex: shell.currentIndex,
                onDestinationSelected: _go,
                destinations: [
                  for (final d in _destinations)
                    NavigationDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: d.label(context.l10n),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final extended = width >= Breakpoints.expanded;
    final hidden = ref.watch(privacyModeProvider);
    return Material(
      color: colors.background,
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(right: BorderSide(color: colors.outline)),
            ),
            child: NavigationRail(
              extended: extended,
              minExtendedWidth: 232,
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _go,
              labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.fromLTRB(Insets.sm, Insets.lg, Insets.sm, Insets.xl),
                child: _Brand(extended: extended),
              ),
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: Insets.lg),
                    child: IconButton(
                      tooltip: hidden ? context.l10n.privacyShow : context.l10n.privacyHide,
                      onPressed: ref.read(privacyModeProvider.notifier).toggle,
                      icon: Icon(
                        hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                ),
              ),
              destinations: [
                for (final d in _destinations)
                  NavigationRailDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: Text(d.label(context.l10n)),
                  ),
              ],
            ),
          ),
          Expanded(child: shell),
        ],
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
        color: colors.income,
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

/// Privacy toggle for app bars on compact screens.
class PrivacyToggleButton extends ConsumerWidget {
  const PrivacyToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(privacyModeProvider);
    return IconButton(
      tooltip: hidden ? context.l10n.privacyShow : context.l10n.privacyHide,
      onPressed: ref.read(privacyModeProvider.notifier).toggle,
      icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined),
    );
  }
}
