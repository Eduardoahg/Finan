import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../domain/savings_validator.dart';
import '../providers.dart';
import 'savings_labels.dart';

/// "Nueva tasa desde…": adds a row to the account's rate history; the
/// previous rate stays for the days before.
class NewRateSheet extends ConsumerStatefulWidget {
  const NewRateSheet({super.key, required this.accountId});

  final String accountId;

  static Future<void> show(BuildContext context, String accountId) => showDialog<void>(
    context: context,
    builder: (_) => NewRateSheet(accountId: accountId),
  );

  @override
  ConsumerState<NewRateSheet> createState() => _NewRateSheetState();
}

class _NewRateSheetState extends ConsumerState<NewRateSheet> {
  final _rate = TextEditingController();
  late DateTime _from;
  Map<String, String> _errors = const {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _from = ref.read(clockProvider).now();
  }

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final bp = RateParser.parse(_rate.text);
    if (bp == null) {
      setState(() => _errors = {'rate': l10n.savingsError('rate')});
      return;
    }
    setState(() => _saving = true);
    final result = await ref
        .read(savingsRepositoryProvider)
        .addRate(widget.accountId, rateBp: bp, effectiveOn: LocalDates.format(_from));
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        Navigator.pop(context);
        showMessage(context, l10n.savingsNewRateSaved);
      case Err(:final failure):
        final fields = failure is ValidationFailure
            ? failure.fieldErrors
            : const <String, String>{};
        if (fields.isEmpty) {
          handleFailure(context, failure);
          return;
        }
        setState(
          () => _errors = {
            for (final k in fields.keys) k: l10n.savingsError(k, rateFromDuplicate: true),
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.savingsNewRateTitle),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.savingsNewRateHint),
            formGap,
            TextField(
              controller: _rate,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                LengthLimitingTextInputFormatter(8),
              ],
              decoration: InputDecoration(
                labelText: l10n.savingsRate,
                hintText: l10n.savingsRateHint,
                suffixText: '%',
                errorText: _errors['rate'],
                errorMaxLines: 2,
              ),
            ),
            formGap,
            DateField(
              label: l10n.savingsRateFrom,
              value: _from,
              errorText: _errors['rateFrom'],
              onChanged: (d) => setState(() => _from = d),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.savingsNewRateCancel)),
        FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.savingsNewRateSave)),
      ],
    );
  }
}
