import 'package:material_ui/material_ui.dart';

import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../domain/loan_progress.dart';
import '../domain/loan_terms_extra.dart';

/// The loan's own annual rate followed by each rate change, oldest first.
/// Nothing for loans without interest.
class LoanRateHistory extends StatelessWidget {
  const LoanRateHistory({super.key, required this.loan, required this.changes});

  final Loan loan;
  final List<LoanRateChange> changes;

  @override
  Widget build(BuildContext context) {
    if (loan.interestMethod == InterestMethod.none) return const SizedBox.shrink();
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.loanRatesTitle),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.percent),
                title: Text(l10n.loanRatesInitial),
                trailing: Text('${LoanProgress.rateText(loan.interestRateBp)} %'),
              ),
              for (final c in changes) ...[
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.trending_flat),
                  title: Text(
                    l10n.loanRatesFrom(LocalDates.short(LocalDates.parse(c.effectiveOn))),
                  ),
                  trailing: Text('${LoanProgress.rateText(c.rateBp)} %'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
