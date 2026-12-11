import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';

/// Direction, name and counterparty of the loan form.
class LoanIdentityFields extends StatelessWidget {
  const LoanIdentityFields({
    super.key,
    required this.direction,
    required this.onDirection,
    required this.name,
    required this.counterparty,
    required this.errors,
  });

  /// [onDirection] is null while the direction is locked.
  final LoanDirection direction;
  final ValueChanged<LoanDirection>? onDirection;
  final TextEditingController name;
  final TextEditingController counterparty;
  final Map<String, String> errors;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<LoanDirection>(
          segments: [
            ButtonSegment(value: LoanDirection.payable, label: Text(l10n.loanFormPayable)),
            ButtonSegment(value: LoanDirection.receivable, label: Text(l10n.loanFormReceivable)),
          ],
          selected: {direction},
          showSelectedIcon: false,
          onSelectionChanged: onDirection == null ? null : (s) => onDirection!(s.first),
        ),
        formGap,
        TextField(
          key: const ValueKey('loan-name'),
          controller: name,
          maxLength: 80,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.loanFormName,
            hintText: l10n.loanFormNameHint,
            errorText: errors['name'],
            counterText: '',
          ),
        ),
        formGap,
        TextField(
          key: const ValueKey('loan-counterparty'),
          controller: counterparty,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: l10n.loanFormCounterparty),
        ),
        formGap,
      ],
    );
  }
}
