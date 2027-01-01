import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../accounts/providers.dart';
import '../../transactions/providers.dart';
import '../providers.dart';
import 'recurring_rule_form.dart';

/// Create or edit a rule, or turn an existing transaction into one
/// ([fromTransactionId]: the form is prefilled from it).
class RecurringRuleFormPage extends ConsumerWidget {
  const RecurringRuleFormPage({super.key, this.ruleId, this.fromTransactionId});

  final String? ruleId;
  final String? fromTransactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    const loading = Scaffold(body: Center(child: CircularProgressIndicator()));
    final accounts = ref.watch(accountsProvider(includeArchived: true)).value;
    if (accounts == null) return loading;
    final list = [for (final a in accounts) a.account];

    final txId = fromTransactionId;
    if (txId != null) {
      return ref
          .watch(transactionByIdProvider(txId))
          .when(
            loading: () => loading,
            error: (_, _) => Scaffold(body: Center(child: Text(l10n.recurringFormLoadError))),
            data: (tx) => tx == null
                ? Scaffold(body: Center(child: Text(l10n.recurringTransactionNotFound)))
                : RecurringRuleForm(accounts: list, transaction: tx),
          );
    }
    final id = ruleId;
    if (id == null) {
      final recent = ref.watch(recentAccountIdsProvider);
      if (!recent.hasValue && !recent.hasError) return loading;
      return RecurringRuleForm(accounts: list, recentAccountIds: recent.value ?? const []);
    }
    return ref
        .watch(recurringRulesProvider)
        .when(
          loading: () => loading,
          error: (_, _) => Scaffold(body: Center(child: Text(l10n.recurringFormLoadError))),
          data: (rules) {
            final rule = rules.where((r) => r.id == id).firstOrNull;
            return rule == null
                ? Scaffold(body: Center(child: Text(l10n.recurringNotFound)))
                : RecurringRuleForm(accounts: list, rule: rule);
          },
        );
  }
}
