import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/providers.dart';
import '../../income_sources/providers.dart';
import '../domain/transaction_entry.dart';
import 'transaction_title.dart';

enum _SortColumn { date, description, account, category, amount }

/// Sortable, paginated table for wide screens.
class TransactionsTable extends ConsumerStatefulWidget {
  const TransactionsTable({
    super.key,
    required this.entries,
    required this.selectedId,
    required this.onSelect,
  });

  final List<TransactionEntry> entries;
  final String? selectedId;
  final ValueChanged<TransactionEntry> onSelect;

  @override
  ConsumerState<TransactionsTable> createState() => _TransactionsTableState();
}

class _TransactionsTableState extends ConsumerState<TransactionsTable> {
  _SortColumn _sort = _SortColumn.date;
  bool _ascending = false;

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsByIdProvider);
    final categories = ref.watch(categoriesByIdProvider);
    final sources = ref.watch(incomeSourcesByIdProvider);

    String account(TransactionEntry e) {
      final from = accounts[e.accountId]?.name ?? '';
      return e.toAccountId == null ? from : '$from → ${accounts[e.toAccountId]?.name ?? ''}';
    }

    String category(TransactionEntry e) => e.categoryId != null
        ? switch (categories[e.categoryId]) {
            final c? => categoryPath(c, categories),
            null => '',
          }
        : e.incomeSourceId != null
        ? sources[e.incomeSourceId]?.name ?? ''
        : '';

    String description(TransactionEntry e) {
      final title = context.l10n.transactionTitle(
        e,
        sourceName: sources[e.incomeSourceId]?.name,
        categoryName: categories[e.categoryId]?.name,
      );
      final who = e.counterpartyName;
      return who == null || who == title ? title : '$title · $who';
    }

    int signedBase(TransactionEntry e) =>
        e.kind == TransactionKind.expense ? -e.baseAmountMinor : e.baseAmountMinor;

    // The entries come newest first: their place settles a tie, since `sort`
    // alone may shuffle movements of the same instant.
    final place = {for (final (i, e) in widget.entries.indexed) e.id: i};
    final sorted = [...widget.entries]
      ..sort((a, b) {
        final c = switch (_sort) {
          _SortColumn.date => a.occurredAt.compareTo(b.occurredAt),
          _SortColumn.description => description(
            a,
          ).toLowerCase().compareTo(description(b).toLowerCase()),
          _SortColumn.account => account(a).toLowerCase().compareTo(account(b).toLowerCase()),
          _SortColumn.category => category(a).toLowerCase().compareTo(category(b).toLowerCase()),
          _SortColumn.amount => signedBase(a).compareTo(signedBase(b)),
        };
        if (c == 0) return place[a.id]!.compareTo(place[b.id]!);
        return _ascending ? c : -c;
      });

    DataColumn column(String label, _SortColumn col, {bool numeric = false}) => DataColumn(
      label: Text(label),
      numeric: numeric,
      onSort: (_, _) => setState(() {
        _ascending = _sort == col
            ? !_ascending
            : col != _SortColumn.date && col != _SortColumn.amount;
        _sort = col;
      }),
    );

    return PaginatedDataTable(
      rowsPerPage: 25,
      showFirstLastButtons: true,
      columnSpacing: 20,
      horizontalMargin: 16,
      showCheckboxColumn: false,
      sortColumnIndex: _sort.index,
      sortAscending: _ascending,
      columns: [
        column(context.l10n.commonDate, _SortColumn.date),
        column(context.l10n.commonDescription, _SortColumn.description),
        column(context.l10n.commonAccount, _SortColumn.account),
        column(context.l10n.transactionsCategoryOrSource, _SortColumn.category),
        column(context.l10n.commonAmount, _SortColumn.amount, numeric: true),
      ],
      source: _Source(
        entries: sorted,
        selectedId: widget.selectedId,
        onSelect: widget.onSelect,
        account: account,
        category: category,
        description: description,
      ),
    );
  }
}

class _Source extends DataTableSource {
  _Source({
    required this.entries,
    required this.selectedId,
    required this.onSelect,
    required this.account,
    required this.category,
    required this.description,
  });

  final List<TransactionEntry> entries;
  final String? selectedId;
  final ValueChanged<TransactionEntry> onSelect;
  final String Function(TransactionEntry) account;
  final String Function(TransactionEntry) category;
  final String Function(TransactionEntry) description;

  @override
  DataRow? getRow(int index) {
    if (index >= entries.length) return null;
    final e = entries[index];
    Widget clipped(String text) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Text(text, overflow: TextOverflow.ellipsis),
    );
    return DataRow.byIndex(
      index: index,
      selected: e.id == selectedId,
      onSelectChanged: (_) => onSelect(e),
      cells: [
        DataCell(Text(LocalDates.short(e.occurredAt))),
        DataCell(clipped(description(e))),
        DataCell(clipped(account(e))),
        DataCell(clipped(category(e))),
        DataCell(
          AmountText(
            e.kind == TransactionKind.expense ? -e.amountMinor : e.amountMinor,
            e.currencyCode,
            tone: switch (e.kind) {
              TransactionKind.income => AmountTone.income,
              TransactionKind.expense => AmountTone.expense,
              TransactionKind.transfer => AmountTone.transfer,
              TransactionKind.adjustment => AmountTone.signed,
            },
          ),
        ),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => entries.length;

  @override
  int get selectedRowCount => selectedId == null ? 0 : 1;
}
