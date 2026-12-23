import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/app_settings.dart';
import '../providers.dart';

class PreferencesPage extends ConsumerWidget {
  const PreferencesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider).value;
    final repo = ref.read(settingsRepositoryProvider);
    if (settings == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    Future<void> run(Future<Result<void>> action) async {
      final result = await action;
      if (!context.mounted) return;
      if (result case Err(:final failure)) handleFailure(context, failure);
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.preferencesTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionLabel(context.l10n.preferencesBaseCurrency),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  key: ValueKey(settings.baseCurrency),
                  initialValue: settings.baseCurrency,
                  decoration: InputDecoration(helperText: context.l10n.preferencesBaseCurrencyHelp),
                  items: [
                    for (final c in Currency.all)
                      DropdownMenuItem(value: c.code, child: Text('${c.code} · ${c.name}')),
                  ],
                  onChanged: (code) {
                    if (code != null && code != settings.baseCurrency) {
                      run(repo.setBaseCurrency(code));
                    }
                  },
                ),
                SectionLabel(context.l10n.preferencesSecondaryCurrencies),
                Wrap(
                  spacing: Insets.sm,
                  runSpacing: Insets.sm,
                  children: [
                    for (final c in Currency.all)
                      if (c.code != settings.baseCurrency)
                        FilterChip(
                          label: Text(c.code),
                          tooltip: c.name,
                          selected: settings.secondaryCurrencies.contains(c.code),
                          onSelected: (selected) {
                            final next = [...settings.secondaryCurrencies];
                            selected ? next.add(c.code) : next.remove(c.code);
                            run(repo.setSecondaryCurrencies(next));
                          },
                        ),
                  ],
                ),
                SectionLabel(context.l10n.preferencesTheme),
                SegmentedButton<AppThemeMode>(
                  segments: [
                    for (final m in AppThemeMode.values)
                      ButtonSegment(value: m, label: Text(m.label)),
                  ],
                  selected: {settings.themeMode},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => run(repo.setThemeMode(s.first)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
