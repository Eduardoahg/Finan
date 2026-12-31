import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import 'loan_detail_page.dart';
import 'loan_list_pane.dart';

/// "Más → Préstamos": tabs Debo / Me deben. From 1024 dp the selected loan
/// opens in a pane next to the list; below it navigates to the detail.
class LoansPage extends ConsumerStatefulWidget {
  const LoansPage({super.key});

  @override
  ConsumerState<LoansPage> createState() => _LoansPageState();
}

class _LoansPageState extends ConsumerState<LoansPage> {
  String? _selectedId;

  void _open(Loan loan, {required bool wide}) {
    if (wide) {
      setState(() => _selectedId = loan.id);
    } else {
      context.push(Routes.loan(loan.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;
    void add() => context.push(Routes.newLoan);

    Widget tab(LoanDirection d) => LoanListPane(
      direction: d,
      selectedId: wide ? _selectedId : null,
      onOpen: (loan) => _open(loan, wide: wide),
      onAdd: add,
    );
    final tabs = TabBarView(children: [tab(LoanDirection.payable), tab(LoanDirection.receivable)]);

    final selected = _selectedId;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          // The sidebar is the way out.
          automaticallyImplyLeading: !wide,
          title: Text(l10n.loansTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.loansTabPayable),
              Tab(text: l10n.loansTabReceivable),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          // Other shell branches also keep a FAB alive; avoid Hero tag clashes.
          heroTag: 'loans-add',
          onPressed: add,
          icon: const Icon(Icons.add),
          label: Text(l10n.loansAdd),
        ),
        body: wide
            ? Row(
                children: [
                  SizedBox(width: 420, child: tabs),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: selected == null
                        ? Center(child: Text(l10n.loansSelectOne))
                        : LoanDetailPage(
                            key: ValueKey(selected),
                            loanId: selected,
                            embedded: true,
                            onClosed: () => setState(() => _selectedId = null),
                          ),
                  ),
                ],
              )
            : tabs,
      ),
    );
  }
}
