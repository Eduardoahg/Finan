import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import 'customs_settings_section.dart';

/// Couriers and customs settings of online purchases.
class PurchaseSettingsPage extends ConsumerWidget {
  const PurchaseSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.purchasesSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: Text(l10n.couriersTitle),
                    subtitle: Text(l10n.couriersSubtitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(Routes.couriers),
                  ),
                ),
                SectionLabel(l10n.customsTitle),
                const CustomsSettingsSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
