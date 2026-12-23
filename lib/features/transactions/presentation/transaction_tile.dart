import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/providers.dart';
import '../../income_sources/providers.dart';
import '../domain/transaction_entry.dart';

/// One movement in a list. With [perspectiveAccountId], transfers are shown
/// as money leaving (−) or entering (+) that account.
class TransactionTile extends ConsumerWidget {
  const TransactionTile({super.key, required this.entry, this.perspectiveAccountId});

  final TransactionEntry entry;
  final String? perspectiveAccountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.finanColors;
    final accounts = ref.watch(accountsByIdProvider);
    final categories = ref.watch(categoriesByIdProvider);
    final sources = ref.watch(incomeSourcesByIdProvider);
    final e = entry;

    final category = e.categoryId == null ? null : categories[e.categoryId];
    final source = e.incomeSourceId == null ? null : sources[e.incomeSourceId];
    final accountName = accounts[e.accountId]?.name ?? context.l10n.commonAccount;

    final String title;
    final List<String> details;
    switch (e.kind) {
      case TransactionKind.transfer:
        title = e.description.isNotEmpty ? e.description : context.l10n.transactionTransfer;
        details = ['$accountName → ${accounts[e.toAccountId]?.name ?? 'Cuenta'}'];
      case TransactionKind.adjustment:
        title = e.description.isNotEmpty
            ? e.description
            : context.l10n.transactionBalanceAdjustment;
        details = [accountName];
      case TransactionKind.income:
      case TransactionKind.expense:
        title = e.description.isNotEmpty
            ? e.description
            : (source?.name ?? category?.name ?? e.counterpartyName ?? e.kind.label);
        details = [
          accountName,
          if (category != null) categoryPath(category, categories),
          if (e.counterpartyName != null && e.counterpartyName != title) e.counterpartyName!,
        ];
    }

    final (IconData icon, Color tint) = switch (e.kind) {
      TransactionKind.transfer => (Icons.swap_horiz, colors.transfer),
      TransactionKind.adjustment => (Icons.tune, colors.textSecondary),
      TransactionKind.income => (
        AppIcons.of(category?.icon, fallback: Icons.south_west),
        colors.income,
      ),
      TransactionKind.expense => (
        AppIcons.of(category?.icon, fallback: Icons.north_east),
        category == null ? colors.expense : colors.token(category.colorToken),
      ),
    };

    final Widget amount = switch (e.kind) {
      TransactionKind.income => AmountText(e.amountMinor, e.currencyCode, tone: AmountTone.income),
      TransactionKind.expense => AmountText(
        e.amountMinor,
        e.currencyCode,
        tone: AmountTone.expense,
      ),
      TransactionKind.adjustment => AmountText(
        e.amountMinor,
        e.currencyCode,
        tone: AmountTone.signed,
      ),
      TransactionKind.transfer when perspectiveAccountId == e.accountId => AmountText(
        -e.amountMinor,
        e.currencyCode,
        tone: AmountTone.signed,
        color: colors.transfer,
      ),
      TransactionKind.transfer when perspectiveAccountId == e.toAccountId => AmountText(
        e.toAmountMinor ?? e.amountMinor,
        e.toCurrencyCode ?? e.currencyCode,
        tone: AmountTone.signed,
        color: colors.transfer,
      ),
      TransactionKind.transfer => AmountText(
        e.amountMinor,
        e.currencyCode,
        tone: AmountTone.transfer,
      ),
    };

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Insets.lg, vertical: Insets.xs),
      leading: TokenAvatar(icon: icon, color: tint),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          ...details,
          if (e.status == TransactionStatus.pending) context.l10n.commonPending,
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 160), child: amount),
      onTap: () => context.push(Routes.editTransaction(e.id)),
    );
  }
}
