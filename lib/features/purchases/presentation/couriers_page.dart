import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';
import 'courier_form_sheet.dart';

class CouriersPage extends ConsumerWidget {
  const CouriersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final couriers = ref.watch(couriersProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.couriersTitle)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'couriers-add',
        onPressed: () => showCourierForm(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.couriersAdd),
      ),
      body: couriers.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.couriersLoadError)),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.local_shipping_outlined,
                title: l10n.couriersEmptyTitle,
                message: l10n.couriersEmptyMessage,
                actionLabel: l10n.couriersAdd,
                onAction: () => showCourierForm(context),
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
                            ListTile(
                              leading: TokenAvatar(
                                icon: Icons.local_shipping_outlined,
                                color: colors.transfer,
                              ),
                              title: Text(list[i].name),
                              subtitle: Wrap(
                                spacing: Insets.sm,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  AmountText(list[i].perLbMinor, list[i].currencyCode),
                                  Text(l10n.courierPerLbShort),
                                  const Text('·'),
                                  AmountText(list[i].fixedFeeMinor, list[i].currencyCode),
                                  Text(l10n.courierFixedShort),
                                ],
                              ),
                              trailing: const Icon(Icons.edit_outlined),
                              onTap: () => showCourierForm(context, courier: list[i]),
                            ),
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
