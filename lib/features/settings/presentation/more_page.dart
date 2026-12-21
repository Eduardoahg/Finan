import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/app_version.dart';
import '../../../core/privacy/privacy_mode.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../auth/providers.dart';
import '../../inbox/providers.dart';
import '../../update/presentation/update_tile.dart';

class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(privacyModeProvider);
    final cloud = ref.watch(cloudEnabledProvider);
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    Widget tile(IconData icon, String title, String subtitle, String route) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(route),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Más')),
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
                    leading: const Icon(Icons.inbox_outlined),
                    title: Text(context.l10n.inboxTitle),
                    subtitle: Text(context.l10n.inboxMoreSubtitle),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (pending > 0) Badge(label: Text('$pending')),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: () => context.push(Routes.inbox),
                  ),
                ),
                const SectionLabel('Organización'),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      tile(
                        Icons.category_outlined,
                        'Categorías',
                        'Gastos e ingresos, con subcategorías',
                        Routes.categories,
                      ),
                      const Divider(indent: 56),
                      tile(
                        Icons.south_west,
                        'Fuentes de ingreso',
                        'Salario, alquileres, freelance y más',
                        Routes.incomeSources,
                      ),
                      const Divider(indent: 56),
                      tile(
                        Icons.event_repeat_outlined,
                        context.l10n.recurringTitle,
                        context.l10n.recurringMoreSubtitle,
                        Routes.recurring,
                      ),
                      const Divider(indent: 56),
                      tile(
                        Icons.handshake_outlined,
                        context.l10n.loansTitle,
                        context.l10n.loansMoreSubtitle,
                        Routes.loans,
                      ),
                      const Divider(indent: 56),
                      tile(
                        Icons.flag_outlined,
                        context.l10n.goalsTitle,
                        context.l10n.goalsMoreSubtitle,
                        Routes.goals,
                      ),
                      const Divider(indent: 56),
                      tile(
                        Icons.local_shipping_outlined,
                        context.l10n.purchasesTitle,
                        context.l10n.purchasesMoreSubtitle,
                        Routes.purchases,
                      ),
                    ],
                  ),
                ),
                const SectionLabel('App'),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      if (cloud) ...[
                        tile(
                          Icons.account_circle_outlined,
                          context.l10n.accountTitle,
                          context.l10n.accountMoreSubtitle,
                          Routes.userAccount,
                        ),
                        const Divider(indent: 56),
                      ],
                      tile(
                        Icons.lock_outline,
                        context.l10n.securityTitle,
                        context.l10n.securityMoreSubtitle,
                        Routes.security,
                      ),
                      const Divider(indent: 56),
                      tile(
                        Icons.tune_outlined,
                        'Preferencias',
                        'Moneda base, monedas y tema',
                        Routes.preferences,
                      ),
                      const Divider(indent: 56),
                      tile(
                        Icons.currency_exchange,
                        'Tasas de cambio',
                        'Historial y tasas actuales',
                        Routes.exchangeRates,
                      ),
                      const Divider(indent: 56),
                      tile(
                        Icons.import_export,
                        'Respaldo e importación',
                        'JSON, CSV y extractos bancarios',
                        Routes.backup,
                      ),
                      const Divider(indent: 56),
                      SwitchListTile(
                        secondary: const Icon(Icons.visibility_off_outlined),
                        title: const Text('Ocultar montos'),
                        subtitle: const Text('Modo privacidad'),
                        value: hidden,
                        onChanged: (_) => ref.read(privacyModeProvider.notifier).toggle(),
                      ),
                      const Divider(indent: 56),
                      const UpdateTile(),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.xl),
                Text(
                  // With an account the data is in the cloud too.
                  cloud ? 'Finan $appVersion' : 'Finan $appVersion · ${context.l10n.moreLocalOnly}',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
