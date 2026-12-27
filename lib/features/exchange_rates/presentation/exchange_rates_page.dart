import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../settings/providers.dart';
import '../domain/exchange_rate.dart';
import '../providers.dart';

class ExchangeRatesPage extends ConsumerWidget {
  const ExchangeRatesPage({super.key});

  static String _label(ExchangeRate r) =>
      '1 ${r.fromCurrency} = ${FxConverter.formatRate(r.rateE8)} ${r.toCurrency}';

  Future<void> _delete(BuildContext context, WidgetRef ref, ExchangeRate rate) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.exchangeRateDeleteTitle),
        content: Text(
          l10n.exchangeRateDeleteBody(_label(rate), LocalDates.short(rate.effectiveOn)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await ref.read(exchangeRateRepositoryProvider).delete(rate.id);
    if (!context.mounted) return;
    if (result case Err(:final failure)) handleFailure(context, failure);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(exchangeRateHistoryProvider).value;
    final settings = ref.watch(appSettingsProvider).value;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.exchangeRatesTitle)),
      floatingActionButton: settings == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => _AddRateDialog(
                  base: settings.baseCurrency,
                  currencies: settings.secondaryCurrencies,
                ),
              ),
              icon: const Icon(Icons.add),
              label: Text(context.l10n.commonRate),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, 96),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.l10n.exchangeRatesIntro, style: text.bodySmall),
                const SizedBox(height: Insets.lg),
                if (history == null)
                  const Center(child: CircularProgressIndicator())
                else if (history.isEmpty)
                  EmptyState(
                    icon: Icons.currency_exchange,
                    title: context.l10n.exchangeRatesEmptyTitle,
                    message: context.l10n.exchangeRatesEmptyMessage,
                  )
                else
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < history.length; i++) ...[
                          if (i > 0) const Divider(),
                          ListTile(
                            title: Text(
                              _label(history[i]),
                              style: text.bodyLarge?.copyWith(
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            subtitle: Text(LocalDates.short(history[i].effectiveOn)),
                            trailing: IconButton(
                              tooltip: context.l10n.commonDelete,
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _delete(context, ref, history[i]),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddRateDialog extends ConsumerStatefulWidget {
  const _AddRateDialog({required this.base, required this.currencies});
  final String base;
  final List<String> currencies;

  @override
  ConsumerState<_AddRateDialog> createState() => _AddRateDialogState();
}

class _AddRateDialogState extends ConsumerState<_AddRateDialog> {
  late String _from = widget.currencies.isNotEmpty
      ? widget.currencies.first
      : Currency.all.firstWhere((c) => c.code != widget.base).code;
  final _rate = TextEditingController();
  DateTime _date = DateTime.now();
  String? _error;

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final parsed = FxConverter.parseRate(_rate.text);
    if (!parsed.isOk) {
      setState(() => _error = context.l10n.commonInvalidRate);
      return;
    }
    final result = await ref
        .read(exchangeRateRepositoryProvider)
        .add(
          fromCurrency: _from,
          toCurrency: widget.base,
          rateE8: parsed.value!,
          effectiveOn: _date,
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context);
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = Currency.all.where((c) => c.code != widget.base).toList();
    return AlertDialog(
      title: Text(context.l10n.exchangeRatesNew),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _from,
              decoration: InputDecoration(labelText: context.l10n.commonCurrency),
              items: [
                for (final c in options)
                  DropdownMenuItem(value: c.code, child: Text('${c.code} · ${c.name}')),
              ],
              onChanged: (v) => setState(() => _from = v ?? _from),
            ),
            formGap,
            TextField(
              controller: _rate,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: '1 $_from = ? ${widget.base}',
                errorText: _error,
              ),
            ),
            formGap,
            DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.commonCancel)),
        FilledButton(onPressed: _save, child: Text(context.l10n.commonSave)),
      ],
    );
  }
}
