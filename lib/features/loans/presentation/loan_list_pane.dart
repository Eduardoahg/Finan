import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../domain/loan_progress.dart';
import '../providers.dart';
import 'loan_tile.dart';

/// Loans of one [direction], active ones first. Card plans are left out:
/// they only show inside their card.
class LoanListPane extends ConsumerWidget {
  const LoanListPane({
    super.key,
    required this.direction,
    required this.onOpen,
    required this.onAdd,
    this.selectedId,
  });

  final LoanDirection direction;
  final ValueChanged<Loan> onOpen;
  final VoidCallback onAdd;
  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final loans = ref.watch(loansProvider);
    final open = ref.watch(openInstallmentsProvider).value ?? const [];
    return loans.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(child: Text(l10n.loansLoadError)),
      data: (all) {
        final list =
            [
              for (final l in all)
                if (l.direction == direction && !l.isCardPlan) l,
            ]..sort(
              (a, b) =>
                  (a.status == LoanStatus.active ? 0 : 1) - (b.status == LoanStatus.active ? 0 : 1),
            );
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.handshake_outlined,
            title: direction == LoanDirection.payable
                ? l10n.loansEmptyPayableTitle
                : l10n.loansEmptyReceivableTitle,
            message: l10n.loansEmptyMessage,
            actionLabel: l10n.loansAdd,
            onAction: onAdd,
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, 96),
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < list.length; i++) ...[
                    if (i > 0) const Divider(indent: 72),
                    LoanTile(
                      loan: list[i],
                      selected: list[i].id == selectedId,
                      next: _next(open, list[i].id),
                      onTap: () => onOpen(list[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static LoanInstallment? _next(List<(Loan, LoanInstallment)> open, String loanId) =>
      LoanProgress.nextOpen([
        for (final (l, i) in open)
          if (l.id == loanId) i,
      ]);
}
