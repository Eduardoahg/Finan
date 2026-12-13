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
import '../../settings/providers.dart';
import '../domain/courier.dart';
import '../providers.dart';

/// Opens the courier form (new when [courier] is null) in a bottom sheet.
Future<void> showCourierForm(BuildContext context, {Courier? courier}) async {
  final saved = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => CourierFormSheet(courier: courier),
  );
  if (saved != null && context.mounted) showMessage(context, saved);
}

class CourierFormSheet extends ConsumerStatefulWidget {
  const CourierFormSheet({super.key, this.courier});

  final Courier? courier;

  @override
  ConsumerState<CourierFormSheet> createState() => _CourierFormSheetState();
}

class _CourierFormSheetState extends ConsumerState<CourierFormSheet> {
  static const _formatter = MoneyFormatter();

  late final TextEditingController _name = TextEditingController(text: widget.courier?.name ?? '');
  late String _currency = widget.courier?.currencyCode ?? 'USD';
  late final TextEditingController _perLb = TextEditingController(text: _initial(true));
  late final TextEditingController _fixed = TextEditingController(text: _initial(false));
  Map<String, String> _errors = const {};
  bool _saving = false;

  String _initial(bool perLb) {
    final c = widget.courier;
    if (c == null) return '';
    final currency = Currency.tryParse(c.currencyCode);
    if (currency == null) return '';
    return _formatter.toEditableText(perLb ? c.perLbMinor : c.fixedFeeMinor, currency);
  }

  @override
  void dispose() {
    _name.dispose();
    _perLb.dispose();
    _fixed.dispose();
    super.dispose();
  }

  /// Empty text counts as zero; anything else must parse.
  (int?, String?) _amount(String text) {
    if (text.trim().isEmpty) return (0, null);
    final parsed = MoneyParser.parse(text, Currency.of(_currency));
    return parsed.isOk ? (parsed.value, null) : (null, parsed.message);
  }

  Future<void> _save() async {
    final (perLb, perLbError) = _amount(_perLb.text);
    final (fixed, fixedError) = _amount(_fixed.text);
    if (perLb == null || fixed == null) {
      setState(() {
        _errors = {'perLbMinor': ?perLbError, 'fixedFeeMinor': ?fixedError};
      });
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final base = widget.courier;
    final courier = Courier(
      id: base?.id ?? '',
      name: _name.text,
      currencyCode: _currency,
      perLbMinor: perLb,
      fixedFeeMinor: fixed,
    );
    final repo = ref.read(courierRepositoryProvider);
    final result = await (base == null ? repo.create(courier) : repo.update(courier));
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context, context.l10n.courierSaved);
      case Err(:final failure):
        setState(() {
          _saving = false;
          _errors = handleFailure(context, failure);
        });
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.courierDeleteTitle),
        content: Text(l10n.courierDeleteMessage),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.courierCancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.courierDelete)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final result = await ref.read(courierRepositoryProvider).delete(widget.courier!.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context, l10n.courierDeleted);
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final base = ref.watch(appSettingsProvider).value?.baseCurrency;
    final currencies = <String>{'USD', ?base, _currency}.toList();
    final currency = Currency.tryParse(_currency);
    final isEdit = widget.courier != null;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Insets.lg,
        Insets.md,
        Insets.lg,
        Insets.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isEdit ? l10n.couriersEditTitle : l10n.couriersNewTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          formGap,
          TextField(
            controller: _name,
            autofocus: !isEdit,
            maxLength: CourierValidator.maxNameLength,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l10n.courierName,
              hintText: l10n.courierNameHint,
              errorText: _errors['name'],
              counterText: '',
            ),
          ),
          formGap,
          DropdownButtonFormField<String>(
            initialValue: _currency,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.courierCurrency,
              errorText: _errors['currencyCode'],
            ),
            items: [
              for (final code in currencies) DropdownMenuItem(value: code, child: Text(code)),
            ],
            onChanged: (code) => setState(() => _currency = code ?? _currency),
          ),
          formGap,
          AmountField(
            controller: _perLb,
            currency: currency,
            label: l10n.courierPerLb,
            errorText: _errors['perLbMinor'],
          ),
          formGap,
          AmountField(
            controller: _fixed,
            currency: currency,
            label: l10n.courierFixedFee,
            errorText: _errors['fixedFeeMinor'],
          ),
          const SizedBox(height: Insets.xl),
          FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.courierSave)),
          if (isEdit)
            TextButton(onPressed: _saving ? null : _delete, child: Text(l10n.courierDelete)),
        ],
      ),
    );
  }
}
