import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/privacy/privacy_mode.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../features/transactions/providers.dart';
import '../features/tutorial/presentation/tutorial_host.dart';
import '../l10n/l10n.dart';
import 'router.dart';
import 'sidebar.dart';

/// Position of Movimientos in [destinations].
const _transactionsIndex = 1;

/// Adaptive navigation: bottom bar (< 600), rail (600–1023), extended
/// sidebar (≥ 1024).
class AdaptiveShell extends ConsumerWidget {
  const AdaptiveShell({super.key, required this.shell, required this.path});

  final StatefulNavigationShell shell;

  /// Address of the screen on show, which tells the sidebar its section.
  final String path;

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
  Widget build(BuildContext context, WidgetRef ref) => TutorialHost(
    onTab: _go,
    child: CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
            context.push(Routes.newTransaction()),
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: (_, event) => _onKey(ref, event),
        child: _layout(context),
      ),
    ),
  );

  Widget _layout(BuildContext context) {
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
                  for (final d in destinations)
                    d.mark(
                      NavigationDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: d.label(context.l10n),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: colors.background,
      child: Row(
        children: [
          Sidebar(
            extended: width >= Breakpoints.expanded,
            branch: shell.currentIndex,
            path: path,
            onBranch: _go,
          ),
          Expanded(child: shell),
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
