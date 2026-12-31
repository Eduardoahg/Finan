import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/shell.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/account.dart';
import '../providers.dart';
import 'account_detail_page.dart';
import 'account_shortcuts.dart';
import 'account_visuals.dart';

class AccountsPage extends ConsumerStatefulWidget {
  const AccountsPage({super.key});

  @override
  ConsumerState<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends ConsumerState<AccountsPage> {
  bool _showArchived = false;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < Breakpoints.medium;
    final wide = width >= Breakpoints.expanded;
    final accounts = ref.watch(accountsProvider(includeArchived: _showArchived));

    final list = _list(accounts, wide: wide);
    final selected = _selectedId;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.navAccounts),
        actions: [
          if (compact) const PrivacyToggleButton(),
          PopupMenuButton<String>(
            tooltip: context.l10n.commonOptions,
            onSelected: (_) => setState(() => _showArchived = !_showArchived),
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: 'archived',
                checked: _showArchived,
                child: Text(context.l10n.commonShowArchived),
              ),
            ],
          ),
          if (!compact)
            Padding(
              padding: const EdgeInsets.only(right: Insets.lg, left: Insets.sm),
              child: FilledButton.icon(
                onPressed: () => context.push(Routes.newAccount),
                icon: const Icon(Icons.add),
                label: Text(context.l10n.accountNewTitle),
              ),
            ),
        ],
      ),
      floatingActionButton: compact
          ? FloatingActionButton.extended(
              onPressed: () => context.push(Routes.newAccount),
              icon: const Icon(Icons.add),
              label: Text(context.l10n.accountNewTitle),
            )
          : null,
      body: wide && (accounts.value?.isNotEmpty ?? false)
          ? Row(
              children: [
                SizedBox(width: 420, child: list),
                const VerticalDivider(width: 1),
                Expanded(
                  child: selected == null
                      ? Center(child: Text(context.l10n.accountsSelectOne))
                      : AccountDetailPage(
                          key: ValueKey(selected),
                          accountId: selected,
                          embedded: true,
                          onClosed: () => setState(() => _selectedId = null),
                        ),
                ),
              ],
            )
          : list,
    );
  }

  Widget _list(AsyncValue<List<AccountWithBalance>> accounts, {required bool wide}) =>
      accounts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => EmptyState(
          icon: Icons.error_outline,
          title: context.l10n.accountsLoadError,
          message: context.l10n.commonReopenApp,
        ),
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: context.l10n.accountsEmptyTitle,
              message: context.l10n.accountsEmptyMessage,
              actionLabel: context.l10n.accountsEmptyAction,
              onAction: () => context.push(Routes.newAccount),
            );
          }
          final groups = <AccountType, List<AccountWithBalance>>{};
          for (final a in list) {
            groups.putIfAbsent(a.account.type, () => []).add(a);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, 96),
            children: [
              ConstrainedContent(
                maxWidth: 820,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The sidebar already has them.
                    if (!wide) const AccountShortcuts(),
                    for (final type in AccountType.values)
                      if (groups[type] case final items?) ...[
                        SectionLabel(type.groupLabel),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (var i = 0; i < items.length; i++) ...[
                                if (i > 0) const Divider(indent: 72),
                                AccountTile(
                                  item: items[i],
                                  selected: wide && items[i].account.id == _selectedId,
                                  onTap: wide
                                      ? () => setState(() => _selectedId = items[i].account.id)
                                      : null,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            ],
          );
        },
      );
}

class AccountTile extends StatelessWidget {
  const AccountTile({super.key, required this.item, this.selected = false, this.onTap});

  final AccountWithBalance item;
  final bool selected;

  /// Opens its page if null.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    final a = item.account;
    final details = [
      if (a.institution != null) a.institution!,
      if (a.last4 != null) '•••• ${a.last4}',
      if (a.isArchived) context.l10n.commonArchived,
    ].join(' · ');
    final available = item.availableCreditMinor;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Insets.lg, vertical: Insets.xs),
      leading: TokenAvatar(icon: accountIcon(a), color: colors.token(a.colorToken)),
      title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: available != null
          ? Row(
              children: [
                Text(
                  '${context.l10n.accountAvailable} ',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Flexible(
                  child: AmountText(
                    available,
                    a.currencyCode,
                    style: AppTextStyles.amountSmall,
                    textAlign: TextAlign.start,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            )
          : (details.isEmpty
                ? Text(a.currencyCode)
                : Text(details, maxLines: 1, overflow: TextOverflow.ellipsis)),
      trailing: AmountText(item.balanceMinor, a.currencyCode),
      selected: selected,
      selectedColor: colors.textPrimary,
      selectedTileColor: colors.surfaceMuted,
      onTap: onTap ?? () => context.push(Routes.account(a.id)),
    );
  }
}
