import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/app_version.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../auth/providers.dart';
import '../../inbox/providers.dart';
import '../../tutorial/domain/tutorial_step.dart';
import '../../tutorial/presentation/tutorial_target.dart';
import 'more_tile.dart';

/// Short menu: the review inbox on top, then the two sub-menus.
class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cloud = ref.watch(cloudEnabledProvider);
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: TutorialTarget(
                    step: TutorialStep.inbox,
                    child: MoreTile(
                      icon: Icons.inbox_outlined,
                      title: l10n.inboxTitle,
                      subtitle: l10n.inboxMoreSubtitle,
                      route: Routes.inbox,
                      badgeCount: pending,
                    ),
                  ),
                ),
                const SizedBox(height: Insets.lg),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      TutorialTarget(
                        step: TutorialStep.otherOptions,
                        child: MoreTile(
                          icon: Icons.apps_outlined,
                          title: l10n.moreOtherOptions,
                          subtitle: l10n.moreOtherOptionsSubtitle,
                          route: Routes.otherOptions,
                        ),
                      ),
                      const Divider(indent: 56),
                      TutorialTarget(
                        step: TutorialStep.settings,
                        child: MoreTile(
                          icon: Icons.settings_outlined,
                          title: l10n.moreSettings,
                          subtitle: l10n.moreSettingsSubtitle,
                          route: Routes.settings,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.xl),
                Text(
                  // With an account the data is in the cloud too.
                  cloud ? 'Finan $appVersion' : 'Finan $appVersion · ${l10n.moreLocalOnly}',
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
