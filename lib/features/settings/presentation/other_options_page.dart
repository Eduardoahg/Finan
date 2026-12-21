import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import 'more_tile.dart';

/// More > Other options: the organizing features.
class OtherOptionsPage extends StatelessWidget {
  const OtherOptionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tiles = [
      MoreTile(
        icon: Icons.category_outlined,
        title: l10n.categoriesTitle,
        subtitle: l10n.categoriesMoreSubtitle,
        route: Routes.categories,
      ),
      MoreTile(
        icon: Icons.south_west,
        title: l10n.incomeSourcesTitle,
        subtitle: l10n.incomeSourcesMoreSubtitle,
        route: Routes.incomeSources,
      ),
      MoreTile(
        icon: Icons.event_repeat_outlined,
        title: l10n.recurringTitle,
        subtitle: l10n.recurringMoreSubtitle,
        route: Routes.recurring,
      ),
      MoreTile(
        icon: Icons.handshake_outlined,
        title: l10n.loansTitle,
        subtitle: l10n.loansMoreSubtitle,
        route: Routes.loans,
      ),
      MoreTile(
        icon: Icons.flag_outlined,
        title: l10n.goalsTitle,
        subtitle: l10n.goalsMoreSubtitle,
        route: Routes.goals,
      ),
      MoreTile(
        icon: Icons.local_shipping_outlined,
        title: l10n.purchasesTitle,
        subtitle: l10n.purchasesMoreSubtitle,
        route: Routes.purchases,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreOtherOptions)),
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
