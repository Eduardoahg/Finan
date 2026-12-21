import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/navigation/pop_or_go.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../exchange_rates/providers.dart';
import '../../recurring/domain/percent_format.dart';
import '../../settings/domain/customs_settings.dart';
import '../../settings/providers.dart';
import '../domain/courier.dart';
import '../domain/customs_estimate.dart';
import '../providers.dart';
import 'customs_breakdown_card.dart';

/// Customs + courier calculator with a live breakdown; "Guardar como compra"
/// stores the estimate as an ordered purchase.
class CustomsCalculatorPage extends ConsumerWidget {
  const CustomsCalculatorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider).value;
    final customs = ref.watch(customsSettingsProvider).value;
    final rates = ref.watch(latestRatesToBaseProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.calcTitle)),
      body: settings == null || customs == null || rates == null
          ? const Center(child: CircularProgressIndicator())
          : _CalculatorForm(
              baseCurrency: settings.baseCurrency,
              customs: customs,
              storedRateE8: rates['USD'],
            ),
    );
  }
}

class _CalculatorForm extends ConsumerStatefulWidget {
  const _CalculatorForm({
    required this.baseCurrency,
    required this.customs,
    required this.storedRateE8,
  });

  final String baseCurrency;
  final CustomsSettings customs;
  final int? storedRateE8;

  @override
  ConsumerState<_CalculatorForm> createState() => _CalculatorFormState();
}

class _CalculatorFormState extends ConsumerState<_CalculatorForm> {
  final _price = TextEditingController();
  final _shipping = TextEditingController();
  final _weight = TextEditingController();
  final _courierOverride = TextEditingController();
  late final TextEditingController _duty = TextEditingController(
    text: formatBpPercent(widget.customs.dutyBp).replaceAll(',', '.'),
  );
  late final TextEditingController _rate = TextEditingController(
    text: widget.storedRateE8 == null ? '' : FxConverter.formatRate(widget.storedRateE8!),
  );
  String? _courierId;
  bool _saving = false;

  bool get _baseIsUsd => widget.baseCurrency == 'USD';

  /// Currency of the manual courier amount: the courier's tariff currency,
  /// or the base currency without a courier.
  String _courierCurrency(List<Courier> couriers) =>
      couriers.where((c) => c.id == _courierId).firstOrNull?.currencyCode ?? widget.baseCurrency;

  @override
  void dispose() {
    _price.dispose();
    _shipping.dispose();
    _weight.dispose();
    _courierOverride.dispose();
    _duty.dispose();
    _rate.dispose();
    super.dispose();
  }

  /// Field errors and, when every field is valid, the estimate input.
  ({Map<String, String> errors, CustomsInput? input}) _read(
    AppLocalizations l10n,
    List<Courier> couriers,
  ) {
    final errors = <String, String>{};
    final price = MoneyParser.parse(_price.text, Currency.usd);
    final shipping = _shipping.text.trim().isEmpty
        ? const DecimalParseResult.ok(0)
        : MoneyParser.parse(_shipping.text, Currency.usd);
    final weight = parseWeightTenths(_weight.text.trim().isEmpty ? '0' : _weight.text);
    final duty = DecimalParser.parseScaled(_duty.text, 2, maxAbs: CustomsSettingsValidator.maxBp);
    final rate = _baseIsUsd
        ? const DecimalParseResult.ok(kFxOne)
        : FxConverter.parseRate(_rate.text);
    final courierCurrency = _courierCurrency(couriers);
    final override = _courierOverride.text.trim().isEmpty
        ? null
        : MoneyParser.parse(_courierOverride.text, Currency.of(courierCurrency));

    if (_price.text.trim().isNotEmpty && !price.isOk) errors['price'] = l10n.calcInvalidValue;
    if (!shipping.isOk) errors['shipping'] = l10n.calcInvalidValue;
    if (weight == null) errors['weight'] = l10n.calcInvalidWeight;
    if (!duty.isOk) errors['duty'] = l10n.customsInvalidPercent;
    if (_rate.text.trim().isNotEmpty && !rate.isOk) errors['rate'] = l10n.calcRateInvalid;
    if (override != null && !override.isOk) errors['courierOverride'] = l10n.calcInvalidValue;

    if (!price.isOk ||
        !shipping.isOk ||
        weight == null ||
        !duty.isOk ||
        !rate.isOk ||
        (override != null && !override.isOk)) {
      return (errors: errors, input: null);
    }
    final courier = couriers.where((c) => c.id == _courierId).firstOrNull;
    return (
      errors: errors,
      input: CustomsInput(
        priceUsdMinor: price.value!,
        shippingUsdMinor: shipping.value!,
        weightTenthsLb: weight,
        courierPerLbMinor: courier?.perLbMinor ?? 0,
        courierFixedMinor: courier?.fixedFeeMinor ?? 0,
        courierCurrency: courierCurrency,
        dutyBp: duty.value!,
        itbisBp: widget.customs.itbisBp,
        thresholdUsdMinor: widget.customs.thresholdUsdMinor,
        baseCurrency: widget.baseCurrency,
        fxRateE8: rate.value!,
        courierOverrideMinor: override?.value,
      ),
    );
  }

  Future<void> _save(CustomsInput input) async {
    final name = await showDialog<String>(context: context, builder: (_) => const _NameDialog());
    if (name == null || !mounted) return;
    setState(() => _saving = true);
    final result = await ref
        .read(onlinePurchaseRepositoryProvider)
        .createFromEstimate(
          name: name,
          input: input,
          estimate: estimateCustoms(input),
          courierId: _courierId,
          orderedOn: LocalDates.format(ref.read(clockProvider).now()),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        context.popOrGo(Routes.purchases);
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final couriers = ref.watch(couriersProvider).value ?? const <Courier>[];
    final read = _read(l10n, couriers);
    final input = read.input;
    final errors = read.errors;
    final base = widget.baseCurrency;
    final rateMissing = !_baseIsUsd && _rate.text.trim().isEmpty;
    void refresh([String? _]) => setState(() {});

    return ListView(
      padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, Insets.xxl),
      children: [
        ConstrainedContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Insets.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AmountField(
                        controller: _price,
                        currency: Currency.usd,
                        label: l10n.calcPrice,
                        errorText: errors['price'],
                        onChanged: refresh,
                      ),
                      formGap,
                      AmountField(
                        controller: _shipping,
                        currency: Currency.usd,
                        label: l10n.calcShipping,
                        errorText: errors['shipping'],
                        onChanged: refresh,
                      ),
                      formGap,
                      TextField(
                        controller: _weight,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: refresh,
                        decoration: InputDecoration(
                          labelText: l10n.calcWeight,
                          helperText: l10n.calcWeightHelp,
                          errorText: errors['weight'],
                        ),
                      ),
                      formGap,
                      DropdownButtonFormField<String?>(
                        key: const ValueKey('calc-courier'),
                        isExpanded: true,
                        initialValue: couriers.any((c) => c.id == _courierId) ? _courierId : null,
                        decoration: InputDecoration(labelText: l10n.calcCourier),
                        items: [
                          DropdownMenuItem<String?>(value: null, child: Text(l10n.calcNoCourier)),
                          for (final c in couriers)
                            DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(c.name, overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (id) => setState(() => _courierId = id),
                      ),
                      formGap,
                      AmountField(
                        key: const ValueKey('calc-courier-override'),
                        controller: _courierOverride,
                        currency: Currency.of(_courierCurrency(couriers)),
                        label: l10n.calcCourierOverride(_courierCurrency(couriers)),
                        helperText: l10n.calcCourierOverrideHint,
                        errorText: errors['courierOverride'],
                        onChanged: refresh,
                      ),
                      formGap,
                      TextField(
                        controller: _duty,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: refresh,
                        decoration: InputDecoration(
                          labelText: l10n.calcDuty,
                          suffixText: '%',
                          errorText: errors['duty'],
                        ),
                      ),
                      if (!_baseIsUsd) ...[
                        formGap,
                        TextField(
                          controller: _rate,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: refresh,
                          decoration: InputDecoration(
                            labelText: l10n.calcRate('USD', base),
                            helperText: rateMissing ? l10n.calcRateRequired : null,
                            errorText: errors['rate'],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Insets.lg),
              if (input != null) ...[
                CustomsBreakdownCard(
                  estimate: estimateCustoms(input),
                  thresholdUsdMinor: input.thresholdUsdMinor,
                  baseCurrency: base,
                ),
                const SizedBox(height: Insets.lg),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 18),
                  const SizedBox(width: Insets.sm),
                  Expanded(
                    child: Text(l10n.calcDisclaimer, style: Theme.of(context).textTheme.bodySmall),
                  ),
                ],
              ),
              const SizedBox(height: Insets.lg),
              FilledButton(
                onPressed: input == null || _saving ? null : () => _save(input),
                child: Text(l10n.calcSave),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.calcSave),
      content: TextField(
        controller: _name,
        autofocus: true,
        maxLength: 80,
        decoration: InputDecoration(labelText: l10n.calcNameLabel, counterText: ''),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.calcNameCancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, _name.text),
          child: Text(l10n.calcNameSave),
        ),
      ],
    );
  }
}
