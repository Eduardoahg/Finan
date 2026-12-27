import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/privacy/privacy_mode.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../auth/providers.dart';
import '../../tutorial/providers.dart';
import '../../update/presentation/update_tile.dart';
import 'more_tile.dart';

/// More > Settings: account, security and app preferences.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(privacyModeProvider);
    final cloud = ref.watch(cloudEnabledProvider);
    final l10n = context.l10n;
    final tiles = <Widget>[
      if (cloud)
        MoreTile(
          icon: Icons.account_circle_outlined,
          title: l10n.accountTitle,
          subtitle: l10n.accountMoreSubtitle,
          route: Routes.userAccount,
        ),
      MoreTile(
        icon: Icons.lock_outline,
        title: l10n.securityTitle,
        subtitle: l10n.securityMoreSubtitle,
        route: Routes.security,
      ),
      MoreTile(
        icon: Icons.tune_outlined,
        title: l10n.preferencesTitle,
        subtitle: l10n.preferencesMoreSubtitle,
        route: Routes.preferences,
      ),
      MoreTile(
        icon: Icons.palette_outlined,
        title: l10n.appearanceTitle,
        subtitle: l10n.appearanceMoreSubtitle,
        route: Routes.appearance,
      ),
      MoreTile(
        icon: Icons.currency_exchange,
        title: l10n.exchangeRatesTitle,
        subtitle: l10n.exchangeRatesMoreSubtitle,
        route: Routes.exchangeRates,
      ),
      MoreTile(
        icon: Icons.import_export,
        title: l10n.backupTitle,
        subtitle: l10n.backupMoreSubtitle,
        route: Routes.backup,
      ),
      SwitchListTile(
        secondary: const Icon(Icons.visibility_off_outlined),
        title: Text(l10n.privacyHide),
        subtitle: Text(l10n.privacyModeSubtitle),
        value: hidden,
        onChanged: (_) => ref.read(privacyModeProvider.notifier).toggle(),
      ),
      ListTile(
        leading: const Icon(Icons.help_outline),
        title: Text(l10n.tutorialReplayTitle),
        subtitle: Text(l10n.tutorialReplaySubtitle),
        onTap: ref.read(tutorialProvider.notifier).start,
      ),
      const UpdateTile(),
      if (cloud)
        MoreTile(
          icon: Icons.bug_report_outlined,
          title: l10n.bugReportTitle,
          subtitle: l10n.bugReportMoreSubtitle,
          route: Routes.bugReport,
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreSettings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const Divider(indent: 56),
                    tiles[i],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
