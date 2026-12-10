import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/clock.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/presentation/transaction_form_page.dart';
import '../domain/occurrence_prefill.dart';
import '../domain/recurring_rule.dart';
import '../providers.dart';

/// Transaction form prefilled from a pending occurrence. Saving posts the
/// occurrence with the edited data and advances the rule.
class OccurrenceEditPage extends ConsumerStatefulWidget {
  const OccurrenceEditPage({super.key, required this.ruleId, required this.dueOn});

  final String ruleId;
  final String dueOn;

  @override
  ConsumerState<OccurrenceEditPage> createState() => _OccurrenceEditPageState();
}

class _OccurrenceEditPageState extends ConsumerState<OccurrenceEditPage> {
  /// Captured once: the rule changes while the form is open (it advances on
  /// save) and the prefill must not.
  RecurringRule? _rule;

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(recurringRulesProvider);
    _rule ??= rules.value?.where((r) => r.id == widget.ruleId).firstOrNull;
    final rule = _rule;
    final prefill = rule == null
        ? null
        : occurrencePrefill(rule, widget.dueOn, ref.read(clockProvider).now());
    if (rule == null || prefill == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: rule == null && rules.isLoading
              ? const CircularProgressIndicator()
              : Text(context.l10n.recurringNotFound),
        ),
      );
    }
    return TransactionFormPage(
      prefill: prefill,
      onSubmitDraft: (draft) =>
          ref.read(recurringRepositoryProvider).post(rule.id, widget.dueOn, edited: draft),
    );
  }
}
