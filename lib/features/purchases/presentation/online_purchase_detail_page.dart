import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../settings/providers.dart';
import '../domain/online_purchase.dart';
import '../providers.dart';
import 'purchase_status_label.dart';
import 'receive_purchase_sheet.dart';

/// One purchase: estimate vs real by part and in total, plus the actions
/// (receive, cancel, delete).
class OnlinePurchaseDetailPage extends ConsumerWidget {
  const OnlinePurchaseDetailPage({super.key, required this.purchaseId});

  final String purchaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final purchase = ref.watch(onlinePurchaseProvider(purchaseId));
    return Scaffold(
      appBar: AppBar(
        title: Text(purchase.value?.name ?? l10n.purchasesTitle),
        actions: [
          if (purchase.value != null)
            IconButton(
              key: const ValueKey('purchase-delete'),
              tooltip: l10n.detailDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref, purchase.value!),
            ),
        ],
      ),
      body: purchase.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.detailLoadError)),
        data: (p) => p == null
            ? Center(child: Text(l10n.detailNotFound))
            : ListView(
                padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, Insets.xxl),
                children: [ConstrainedContent(child: _Body(purchase: p))],
              ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, OnlinePurchase p) async {
    final l10n = context.l10n;
    final ok = await _confirm(
      context,
      title: l10n.detailDeleteTitle,
      message: l10n.detailDeleteMessage,
      confirm: l10n.detailDeleteConfirm,
      cancel: l10n.detailCancelKeep,
    );
    if (!ok || !context.mounted) return;
    final result = await ref.read(onlinePurchaseRepositoryProvider).delete(p.id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        context.go(Routes.purchases);
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  required String cancel,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(confirm)),
        ],
      ),
    ) ??
    false;

class _Body extends ConsumerWidget {
  const _Body({required this.purchase});

  final OnlinePurchase purchase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = context.finanColors;
    final p = purchase;
    final received = p.status == PurchaseStatus.received;
    final ordered = p.status == PurchaseStatus.ordered;
    final base = ref.watch(appSettingsProvider).value?.baseCurrency;
    final mismatch = base != null && base != p.baseCurrency;
    final cur = p.baseCurrency;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Insets.sm),
          child: Wrap(
            spacing: Insets.sm,
            children: [
              Text(purchaseStatusLabel(l10n, p.status), style: text.titleSmall),
              const Text('·'),
              Text(l10n.purchaseOrderedOn(LocalDates.short(LocalDates.parse(p.orderedOn)))),
            ],
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: Column(
              children: [
                _Row(
                  label: '',
                  estimated: Text(l10n.detailEstimated, style: text.labelMedium),
                  real: Text(l10n.detailReal, style: text.labelMedium),
                ),
                const Divider(),
                _Row(
                  label: l10n.detailProduct,
                  estimated: AmountText(p.estProductMinor, cur),
                  real: _real(
                    received,
                    p.partOf(PurchaseRole.product) != null || p.productLoanId != null,
                    p.realProductMinor,
                    cur,
                  ),
                ),
                _Row(
                  label: l10n.detailCourier,
                  estimated: AmountText(p.estCourierMinor, cur),
                  real: _real(
                    received,
                    p.partOf(PurchaseRole.courier) != null,
                    p.realCourierMinor,
                    cur,
                  ),
                ),
                _Row(
                  label: l10n.detailTaxes,
                  estimated: AmountText(p.estTaxesMinor, cur),
                  real: _real(
                    received,
                    p.partOf(PurchaseRole.taxes) != null,
                    p.realTaxesMinor,
                    cur,
                  ),
                ),
                const Divider(),
                _Row(
                  label: l10n.detailTotal,
                  bold: true,
                  estimated: AmountText(p.estTotalMinor, cur),
                  real: received ? AmountText(p.realTotalMinor, cur) : const Text('—'),
                ),
                if (received) ...[
                  const SizedBox(height: Insets.sm),
                  _Row(
                    label: l10n.detailDifference,
                    estimated: const SizedBox.shrink(),
                    real: AmountText(
                      p.differenceMinor,
                      cur,
                      tone: AmountTone.signed,
                      // Paying more than estimated is the bad direction.
                      color: p.differenceMinor > 0
                          ? colors.expense
                          : (p.differenceMinor < 0 ? colors.income : colors.textPrimary),
                    ),
                  ),
                ],
                if (p.productLoanId != null) ...[
                  const SizedBox(height: Insets.md),
                  Row(
                    children: [
                      Icon(Icons.credit_card_outlined, size: 18, color: colors.transfer),
                      const SizedBox(width: Insets.sm),
                      Expanded(child: Text(l10n.detailPlanNote, style: text.bodySmall)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        if (ordered) ...[
          const SizedBox(height: Insets.lg),
          if (mismatch) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: colors.warning),
                const SizedBox(width: Insets.sm),
                Expanded(
                  child: Text(
                    l10n.detailCurrencyMismatch(p.baseCurrency, base),
                    style: text.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Insets.md),
          ],
          FilledButton.icon(
            key: const ValueKey('purchase-receive'),
            onPressed: mismatch ? null : () => _receive(context),
            icon: const Icon(Icons.inventory_2_outlined),
            label: Text(l10n.detailReceive),
          ),
          TextButton(
            key: const ValueKey('purchase-cancel'),
            onPressed: () => _cancel(context, ref),
            child: Text(l10n.detailCancel),
          ),
        ],
      ],
    );
  }

  static Widget _real(bool received, bool linked, int minor, String currency) =>
      received && linked ? AmountText(minor, currency) : const Text('—');

  Future<void> _receive(BuildContext context) async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ReceivePurchaseSheet(purchase: purchase),
    );
    if (done == true && context.mounted) showMessage(context, context.l10n.receiveDone);
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final ok = await _confirm(
      context,
      title: l10n.detailCancelTitle,
      message: l10n.detailCancelMessage,
      confirm: l10n.detailCancelConfirm,
      cancel: l10n.detailCancelKeep,
    );
    if (!ok || !context.mounted) return;
    final result = await ref.read(onlinePurchaseRepositoryProvider).cancel(purchase.id);
    if (!context.mounted) return;
    if (result case Err(:final failure)) handleFailure(context, failure);
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.estimated, required this.real, this.bold = false});

  final String label;
  final Widget estimated;
  final Widget real;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(label, style: bold ? text.titleSmall : text.bodyMedium)),
          Expanded(
            flex: 3,
            child: Align(alignment: Alignment.centerRight, child: estimated),
          ),
          Expanded(
            flex: 3,
            child: Align(alignment: Alignment.centerRight, child: real),
          ),
        ],
      ),
    );
  }
}
