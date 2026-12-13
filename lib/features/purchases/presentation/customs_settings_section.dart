import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../recurring/domain/percent_format.dart';
import '../../settings/domain/customs_settings.dart';
import '../../settings/providers.dart';

/// Editable customs defaults: duty-free threshold (USD), ITBIS and duty.
class CustomsSettingsSection extends ConsumerWidget {
  const CustomsSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(customsSettingsProvider);
    return settings.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(Insets.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (value) => _CustomsForm(initial: value),
    );
  }
}

class _CustomsForm extends ConsumerStatefulWidget {
  const _CustomsForm({required this.initial});

  final CustomsSettings initial;

  @override
  ConsumerState<_CustomsForm> createState() => _CustomsFormState();
}

class _CustomsFormState extends ConsumerState<_CustomsForm> {
  late final TextEditingController _threshold = TextEditingController(
    text: const MoneyFormatter().toEditableText(widget.initial.thresholdUsdMinor, Currency.usd),
  );
  late final TextEditingController _itbis = TextEditingController(
    text: _percentText(widget.initial.itbisBp),
  );
  late final TextEditingController _duty = TextEditingController(
    text: _percentText(widget.initial.dutyBp),
  );
  Map<String, String> _errors = const {};
  bool _saving = false;

  /// `1800` -> `18`, `1850` -> `18.5` (editable text uses a dot).
  static String _percentText(int bp) => formatBpPercent(bp).replaceAll(',', '.');

  @override
  void dispose() {
    _threshold.dispose();
    _itbis.dispose();
    _duty.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final threshold = MoneyParser.parse(_threshold.text, Currency.usd);
    final itbis = DecimalParser.parseScaled(_itbis.text, 2, maxAbs: CustomsSettingsValidator.maxBp);
    final duty = DecimalParser.parseScaled(_duty.text, 2, maxAbs: CustomsSettingsValidator.maxBp);
    if (!threshold.isOk || !itbis.isOk || !duty.isOk) {
      setState(() {
        _errors = {
          if (!threshold.isOk) 'thresholdUsdMinor': threshold.message!,
          if (!itbis.isOk) 'itbisBp': l10n.customsInvalidPercent,
          if (!duty.isOk) 'dutyBp': l10n.customsInvalidPercent,
        };
      });
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final result = await ref
        .read(settingsRepositoryProvider)
        .saveCustoms(
          CustomsSettings(
            thresholdUsdMinor: threshold.value!,
            itbisBp: itbis.value!,
            dutyBp: duty.value!,
          ),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        showMessage(context, l10n.customsSaved);
      case Err(:final failure):
        setState(() => _errors = handleFailure(context, failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.customsHelp, style: Theme.of(context).textTheme.bodySmall),
            formGap,
            AmountField(
              controller: _threshold,
              currency: Currency.usd,
              label: l10n.customsThreshold,
              errorText: _errors['thresholdUsdMinor'],
            ),
            formGap,
            _PercentField(
              controller: _itbis,
              label: l10n.customsItbis,
              errorText: _errors['itbisBp'],
            ),
            formGap,
            _PercentField(controller: _duty, label: l10n.customsDuty, errorText: _errors['dutyBp']),
            const SizedBox(height: Insets.lg),
            FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.customsSave)),
          ],
        ),
      ),
    );
  }
}

class _PercentField extends StatelessWidget {
  const _PercentField({required this.controller, required this.label, this.errorText});

  final TextEditingController controller;
  final String label;
  final String? errorText;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label, suffixText: '%', errorText: errorText),
  );
}
