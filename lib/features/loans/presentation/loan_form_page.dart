import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../accounts/providers.dart';
import '../../cards/presentation/card_plan_form_page.dart';
import '../providers.dart';
import 'loan_form.dart';

/// Create ([loanId] null) or edit a loan. Loan accounts never appear as
/// payment accounts (`accountsProvider` hides them).
class LoanFormPage extends ConsumerWidget {
  const LoanFormPage({super.key, this.loanId});

  final String? loanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    const loading = Scaffold(body: Center(child: CircularProgressIndicator()));
    final accounts = ref.watch(accountsProvider(includeArchived: true)).value;
    if (accounts == null) return loading;
    final list = [for (final a in accounts) a.account];

    final id = loanId;
    if (id == null) return LoanForm(accounts: list);

    final loan = ref.watch(loanProvider(id));
    final installments = ref.watch(loanInstallmentsProvider(id)).value;
    final payments = ref.watch(loanPaymentsProvider(id)).value;
    final insurances = ref.watch(loanInsurancesProvider(id)).value;
    final guarantees = ref.watch(loanGuaranteesProvider(id)).value;
    if (loan.isLoading ||
        installments == null ||
        payments == null ||
        insurances == null ||
        guarantees == null) {
      return loading;
    }
    final value = loan.value;
    if (value == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(loan.hasError ? l10n.loanFormLoadError : l10n.loanNotFound)),
      );
    }
    // The generic form does not send the card plan fields: never edit a
    // card plan with it.
    final cardId = value.cardAccountId;
    if (value.isCardPlan && cardId != null) {
      return CardPlanFormPage(key: ValueKey(id), cardAccountId: cardId, loanId: id);
    }
    // Keyed so the form is built once per loan, not on every stream emission
    // (a rebuild would drop what the user typed).
    return LoanForm(
      key: ValueKey(id),
      accounts: list,
      loan: value,
      installments: installments,
      payments: payments,
      insurances: insurances,
      guarantees: guarantees,
    );
  }
}
