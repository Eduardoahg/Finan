import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/color_swatches.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/providers.dart';
import '../domain/appearance.dart';
import '../providers.dart';

/// More > Settings > Appearance: theme, accent color and home page.
class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final theme = ref.watch(appSettingsProvider).value?.themeMode;
    final look = ref.watch(appearanceSettingsProvider);
    final notifier = ref.read(appearanceSettingsProvider.notifier);

    Future<void> run(Future<Result<void>> action) async {
      final result = await action;
      if (!context.mounted) return;
      if (result case Err(:final failure)) handleFailure(context, failure);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appearanceTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionLabel(l10n.preferencesTheme),
                SegmentedButton<AppThemeMode>(
                  segments: [
                    for (final m in AppThemeMode.values)
                      ButtonSegment(value: m, label: Text(m.label)),
                  ],
                  selected: {?theme},
                  emptySelectionAllowed: theme == null,
                  showSelectedIcon: false,
                  onSelectionChanged: theme == null
                      ? null
                      : (s) => run(ref.read(settingsRepositoryProvider).setThemeMode(s.first)),
                ),
                SectionLabel(l10n.appearanceAccent),
                ColorSwatches(
                  tokens: FinanColors.accentTokens,
                  colorOf: (token) => colors.accents[token]!,
                  value: FinanColors.accentTokens.contains(look.accent)
                      ? look.accent
                      : FinanColors.defaultAccent,
                  onChanged: (token) => run(notifier.setAccent(token)),
                ),
                const SizedBox(height: Insets.sm),
                Text(l10n.appearanceAccentHelp, style: text.bodySmall),
                SectionLabel(l10n.appearanceHome),
                Text(l10n.appearanceHomeHelp, style: text.bodySmall),
                const SizedBox(height: Insets.sm),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final (i, section) in look.sections.indexed) ...[
                        if (i > 0) const Divider(),
                        _SectionRow(
                          key: ValueKey(section),
                          name: _name(l10n, section),
                          note: section == HomeSection.loanAlerts && look.hidden.contains(section)
                              ? l10n.homeSectionLoanAlertsHidden
                              : null,
                          shown: !look.hidden.contains(section),
                          onToggle: () => run(notifier.toggle(section)),
                          onUp: i == 0 ? null : () => run(notifier.move(section, up: true)),
                          onDown: i == look.sections.length - 1
                              ? null
                              : () => run(notifier.move(section, up: false)),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: Insets.lg),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: look == Appearance.original ? null : () => run(notifier.reset()),
                    icon: const Icon(Icons.restart_alt),
                    label: Text(l10n.appearanceReset),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _name(AppLocalizations l10n, HomeSection section) => switch (section) {
    HomeSection.netWorth => l10n.dashboardNetWorth,
    HomeSection.month => l10n.homeSectionMonth,
    HomeSection.byType => l10n.homeSectionByType,
    HomeSection.inbox => l10n.homeSectionInbox,
    HomeSection.insights => l10n.insightsTitle,
    HomeSection.loanAlerts => l10n.homeSectionLoanAlerts,
    HomeSection.cardPayments => l10n.dashboardUpcomingPayments,
    HomeSection.week => l10n.upcomingWeekTitle,
    HomeSection.recent => l10n.dashboardRecent,
  };
}

class _SectionRow extends StatelessWidget {
  const _SectionRow({
    super.key,
    required this.name,
    required this.note,
    required this.shown,
    required this.onToggle,
    required this.onUp,
    required this.onDown,
  });

  final String name;
  final String? note;
  final bool shown;
  final VoidCallback onToggle;
  final VoidCallback? onUp;
  final VoidCallback? onDown;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: const EdgeInsets.only(left: Insets.sm),
          title: Text(name),
          subtitle: note == null ? null : Text(note!),
          value: shown,
          onChanged: (_) => onToggle(),
        ),
      ),
      IconButton(
        tooltip: context.l10n.homeSectionUp(name),
        icon: const Icon(Icons.arrow_upward),
        onPressed: onUp,
      ),
      IconButton(
        tooltip: context.l10n.homeSectionDown(name),
        icon: const Icon(Icons.arrow_downward),
        onPressed: onDown,
      ),
    ],
  );
}
