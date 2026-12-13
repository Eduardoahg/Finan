import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/online_purchase.dart';
import '../providers.dart';
import 'purchase_status_label.dart';

/// "Compras en línea": ordered purchases first, then the rest.
class OnlinePurchasesPage extends ConsumerWidget {
  const OnlinePurchasesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final purchases = ref.watch(onlinePurchasesProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.purchasesTitle),
        actions: [
          IconButton(
            key: const ValueKey('purchases-settings'),
            tooltip: l10n.purchasesSettingsTooltip,
            icon: const Icon(Icons.tune_outlined),
            onPressed: () => context.push(Routes.purchaseSettings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Other shell branches also keep a FAB alive; avoid Hero tag clashes.
        heroTag: 'purchases-add',
        onPressed: () => context.push(Routes.newPurchase),
        icon: const Icon(Icons.calculate_outlined),
        label: Text(l10n.purchasesNew),
      ),
      body: purchases.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.purchasesLoadError)),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.local_shipping_outlined,
                title: l10n.purchasesEmptyTitle,
                message: l10n.purchasesEmptyMessage,
                actionLabel: l10n.purchasesNew,
                onAction: () => context.push(Routes.newPurchase),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, 96),
                children: [
                  ConstrainedContent(
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var i = 0; i < list.length; i++) ...[
                            if (i > 0) const Divider(indent: 72),
                            _PurchaseTile(purchase: list[i]),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _PurchaseTile extends StatelessWidget {
  const _PurchaseTile({required this.purchase});

  final OnlinePurchase purchase;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final received = purchase.status == PurchaseStatus.received;
    final (IconData icon, Color tint) = switch (purchase.status) {
      PurchaseStatus.ordered => (Icons.local_shipping_outlined, colors.transfer),
      PurchaseStatus.received => (Icons.inventory_2_outlined, colors.income),
      PurchaseStatus.cancelled => (Icons.block_outlined, colors.textSecondary),
    };
    return ListTile(
      key: ValueKey('purchase-${purchase.id}'),
      leading: TokenAvatar(icon: icon, color: tint),
      title: Text(purchase.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Wrap(
        spacing: Insets.sm,
        children: [
          Text(purchaseStatusLabel(l10n, purchase.status)),
          const Text('·'),
          Text(LocalDates.short(LocalDates.parse(purchase.orderedOn))),
        ],
      ),
      trailing: AmountText(
        received ? purchase.realTotalMinor : purchase.estTotalMinor,
        purchase.baseCurrency,
      ),
      onTap: () => context.push(Routes.purchase(purchase.id)),
    );
  }
}
