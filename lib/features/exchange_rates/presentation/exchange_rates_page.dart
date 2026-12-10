import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../settings/providers.dart';
import '../providers.dart';

class ExchangeRatesPage extends ConsumerWidget {
  const ExchangeRatesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(exchangeRateHistoryProvider).value;
    final settings = ref.watch(appSettingsProvider).value;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Tasas de cambio')),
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
              label: const Text('Tasa'),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, 96),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Se usan para el patrimonio neto y como sugerencia al registrar movimientos. '
                  'Cambiar una tasa no modifica movimientos ya guardados.',
                  style: text.bodySmall,
                ),
                const SizedBox(height: Insets.lg),
                if (history == null)
                  const Center(child: CircularProgressIndicator())
                else if (history.isEmpty)
                  const EmptyState(
                    icon: Icons.currency_exchange,
                    title: 'Sin tasas registradas',
                    message:
                        'Se guardan solas al registrar movimientos en otra moneda, '
                        'o puedes agregarlas aquí.',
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
                              '1 ${history[i].fromCurrency} = '
                              '${FxConverter.formatRate(history[i].rateE8)} ${history[i].toCurrency}',
                              style: text.bodyLarge?.copyWith(
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            subtitle: Text(LocalDates.short(history[i].effectiveOn)),
                            trailing: IconButton(
                              tooltip: 'Eliminar',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                final result = await ref
                                    .read(exchangeRateRepositoryProvider)
                                    .delete(history[i].id);
                                if (!context.mounted) return;
                                if (result case Err(:final failure)) {
                                  handleFailure(context, failure);
                                }
                              },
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
      setState(() => _error = 'Indica una tasa válida');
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
      title: const Text('Nueva tasa'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _from,
              decoration: const InputDecoration(labelText: 'Moneda'),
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
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}
