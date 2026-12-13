import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/decimal_parser.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../providers.dart';

/// Notes (or removes) the minimum payment of the statement cut on
/// [statementOn].
class MinPaymentDialog extends ConsumerStatefulWidget {
  const MinPaymentDialog({
    super.key,
    required this.account,
    required this.statementOn,
    this.currentMinor,
  });

  final Account account;
  final DateTime statementOn;
  final int? currentMinor;

  @override
  ConsumerState<MinPaymentDialog> createState() => _MinPaymentDialogState();
}

class _MinPaymentDialogState extends ConsumerState<MinPaymentDialog> {
  late final TextEditingController _amount;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final current = widget.currentMinor;
    _amount = TextEditingController(
      text: current == null
          ? ''
          : const MoneyFormatter().toEditableText(current, widget.account.currency),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save({required bool clear}) async {
    int? minor;
    if (!clear) {
      final parsed = MoneyParser.parse(_amount.text, widget.account.currency);
      if (!parsed.isOk) {
        setState(() => _error = parsed.message);
        return;
      }
      minor = parsed.value;
    }
    setState(() => _saving = true);
    final l10n = context.l10n;
    final result = await ref
        .read(cardRepositoryProvider)
        .setMinPayment(widget.account.id, LocalDates.format(widget.statementOn), minor);
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        Navigator.pop(context);
        showMessage(context, l10n.cardMinPaymentSaved);
      case Err(failure: final ValidationFailure v):
        setState(() => _error = v.fieldErrors.values.firstOrNull ?? v.message);
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.cardMinPaymentTitle(LocalDates.short(widget.statementOn))),
      content: SizedBox(
        width: 360,
        child: AmountField(
          key: const ValueKey('card-min-payment-field'),
          controller: _amount,
          currency: widget.account.currency,
          label: l10n.cardMinPaymentField,
          errorText: _error,
          autofocus: true,
        ),
      ),
      actions: [
        if (widget.currentMinor != null)
          TextButton(
            onPressed: _saving ? null : () => _save(clear: true),
            child: Text(l10n.cardMinPaymentClear),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cardMinPaymentCancel)),
        FilledButton(
          key: const ValueKey('card-min-payment-save'),
          onPressed: _saving ? null : () => _save(clear: false),
          child: Text(l10n.cardMinPaymentSave),
        ),
      ],
    );
  }
}
