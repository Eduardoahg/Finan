import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../domain/loan_payment_defaults.dart';
import '../domain/loan_progress.dart';
import '../domain/loan_rate.dart';
import '../providers.dart';
import 'insurance_sheet.dart';
import 'interest_only_notice.dart';
import 'loan_actions.dart';
import 'loan_insurances_card.dart';
import 'loan_payment_history.dart';
import 'loan_payment_launcher.dart' as launcher;
import 'loan_rate_history.dart';
import 'loan_schedule_list.dart';
import 'loan_summary_card.dart';

/// Loan detail: summary, schedule and payment history. [embedded] is the
/// right pane of the wide layout (no back button; [onClosed] after delete).
class LoanDetailPage extends ConsumerWidget {
  const LoanDetailPage({
    super.key,
    required this.loanId,
    this.embedded = false,
    this.onClosed,
    this.cardAccountId,
  });

  final String loanId;

  /// Opened from a card: the loan must be a plan of that card.
  final String? cardAccountId;
  final bool embedded;
  final VoidCallback? onClosed;

  Future<void> _delete(BuildContext context, WidgetRef ref, Loan loan) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.loanDeleteTitle),
        content: Text(l10n.loanDeleteBody(loan.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.loanDeleteCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.finanColors.error,
              foregroundColor: context.finanColors.surface,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.loanDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await ref.read(loanRepositoryProvider).delete(loan.id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        if (embedded) {
          onClosed?.call();
          showMessage(context, l10n.loanDeleted);
        } else {
          // Wait for the exit: pages kept alive below would show the
          // snackbar too (duplicate Hero tags).
          final messenger = ScaffoldMessenger.of(context);
          final route = ModalRoute.of(context);
          context.pop();
          final Future<void> exited = route?.completed ?? Future<void>.value();
          unawaited(
            exited.then((_) => messenger.showSnackBar(SnackBar(content: Text(l10n.loanDeleted)))),
          );
        }
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final loan = ref.watch(loanProvider(loanId));
    final installments = ref.watch(loanInstallmentsProvider(loanId)).value ?? const [];
    final payments = ref.watch(loanPaymentsProvider(loanId)).value ?? const [];
    final rateChanges = ref.watch(loanRateChangesProvider(loanId)).value ?? const [];
    final insurances = ref.watch(loanInsurancesProvider(loanId)).value ?? const [];
    final today = LocalDates.format(ref.watch(clockProvider).now());
    final undoTarget = LoanPaymentDefaults.undoTarget(payments);

    return loan.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(body: Center(child: Text(l10n.loansLoadError))),
      data: (l) {
        if (l == null || (cardAccountId != null && l.cardAccountId != cardAccountId)) {
          return Scaffold(
            appBar: AppBar(automaticallyImplyLeading: !embedded),
            body: Center(child: Text(l10n.loanNotFound)),
          );
        }
        // Insurances only exist on what the user owes, and only while active;
        // a card plan never carries them.
        final manageable =
            l.direction == LoanDirection.payable && l.status == LoanStatus.active && !l.isCardPlan;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: !embedded,
            title: Text(l.name),
            actions: [
              IconButton(
                tooltip: l10n.loanEdit,
                icon: const Icon(Icons.edit_outlined),
                // A card plan is edited with its own form (the generic one
                // does not send the plan fields).
                onPressed: () => context.push(switch (l.cardAccountId) {
                  final cardId? when l.isCardPlan => Routes.editCardPlan(cardId, l.id),
                  _ => Routes.editLoan(l.id),
                }),
              ),
              IconButton(
                tooltip: l10n.loanDelete,
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, ref, l),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(Insets.lg),
            children: [
              ConstrainedContent(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LoanSummaryCard(
                      loan: l,
                      installments: installments,
                      payments: payments,
                      currentRateBp: LoanRate.currentAnnualBp(l.interestRateBp, rateChanges, today),
                    ),
                    const SizedBox(height: Insets.md),
                    if (l.interestMethod == InterestMethod.interestOnly &&
                        l.status == LoanStatus.active &&
                        LoanProgress.interestOnlyStuck(payments))
                      const InterestOnlyNotice(),
                    LoanActions(
                      loan: l,
                      onPay: () => launcher.payInstallment(context, l),
                      onExtra: () => launcher.payExtra(context, l),
                      onRepay: () => launcher.recordUnscheduled(context, l),
                      onWriteOff: () => launcher.writeOffLoan(context, ref, l),
                      onUndo: undoTarget == null
                          ? null
                          : () => launcher.undoLastPayment(context, ref, l, undoTarget),
                      onChangeRate: l.interestMethod == InterestMethod.none
                          ? null
                          : () => launcher.changeRate(context, l),
                      onUndoRate: rateChanges.isEmpty
                          ? null
                          : () => launcher.undoRateChange(context, ref, l),
                    ),
                    LoanScheduleList(loan: l, installments: installments, today: today),
                    LoanRateHistory(loan: l, changes: rateChanges),
                    if (!l.isCardPlan)
                      LoanInsurancesCard(
                        loan: l,
                        insurances: insurances,
                        onAdd: manageable
                            ? () => launcher.manageInsurance(context, l, InsuranceSheetMode.add)
                            : null,
                        onChangeAmount: manageable
                            ? (i) => launcher.manageInsurance(
                                context,
                                l,
                                InsuranceSheetMode.changeAmount,
                                insurance: i,
                              )
                            : null,
                        onEnd: manageable
                            ? (i) => launcher.manageInsurance(
                                context,
                                l,
                                InsuranceSheetMode.end,
                                insurance: i,
                              )
                            : null,
                      ),
                    LoanPaymentHistory(loan: l, payments: payments),
                    const SizedBox(height: Insets.xl),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
