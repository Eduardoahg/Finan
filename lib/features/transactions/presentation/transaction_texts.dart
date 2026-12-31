import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/providers.dart';
import '../../income_sources/domain/income_source.dart';
import '../../income_sources/providers.dart';
import '../domain/transaction_entry.dart';
import 'transaction_title.dart';

/// What the tables of movements say in each column.
class TransactionTexts {
  TransactionTexts.of(BuildContext context, WidgetRef ref)
    : _l10n = context.l10n,
      _accounts = ref.watch(accountsByIdProvider),
      _categories = ref.watch(categoriesByIdProvider),
      _sources = ref.watch(incomeSourcesByIdProvider);

  final AppLocalizations _l10n;
  final Map<String, Account> _accounts;
  final Map<String, Category> _categories;
  final Map<String, IncomeSource> _sources;

  String account(TransactionEntry e) {
    final from = _accounts[e.accountId]?.name ?? '';
    return e.toAccountId == null ? from : '$from → ${_accounts[e.toAccountId]?.name ?? ''}';
  }

  String category(TransactionEntry e) => e.categoryId != null
      ? switch (_categories[e.categoryId]) {
          final c? => categoryPath(c, _categories),
          null => '',
        }
      : e.incomeSourceId != null
      ? _sources[e.incomeSourceId]?.name ?? ''
      : '';

  String description(TransactionEntry e) {
    final title = _l10n.transactionTitle(
      e,
      sourceName: _sources[e.incomeSourceId]?.name,
      categoryName: _categories[e.categoryId]?.name,
    );
    final who = e.counterpartyName;
    return who == null || who == title ? title : '$title · $who';
  }

  static Widget amount(TransactionEntry e) => AmountText(
    e.kind == TransactionKind.expense ? -e.amountMinor : e.amountMinor,
    e.currencyCode,
    tone: switch (e.kind) {
      TransactionKind.income => AmountTone.income,
      TransactionKind.expense => AmountTone.expense,
      TransactionKind.transfer => AmountTone.transfer,
      TransactionKind.adjustment => AmountTone.signed,
    },
  );
}
