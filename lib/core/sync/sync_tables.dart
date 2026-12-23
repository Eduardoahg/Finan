// Static facts about the 23 synced tables, mirrored from the server
// migrations and the Drift schema. `test/supabase/schema_parity_test.dart`
// keeps them honest.

/// A row foreign key between two synced tables.
class SyncForeignKey {
  const SyncForeignKey(this.childTable, this.column, this.parentTable);

  final String childTable;
  final String column;
  final String parentTable;
}

/// Push/pull order: parents before children. `categories.parent_id` points to
/// the same table; the engine orders those rows itself.
const List<String> syncTableOrder = [
  'user_settings',
  'accounts',
  'categories',
  'counterparties',
  'income_sources',
  'tags',
  'couriers',
  'exchange_rates',
  'loans',
  'loan_installments',
  'loan_rate_changes',
  'loan_insurances',
  'loan_guarantees',
  'recurring_rules',
  'online_purchases',
  'transactions',
  'transaction_tags',
  'loan_payments',
  'savings_profiles',
  'savings_rates',
  'savings_goals',
  'goal_contributions',
  'card_statement_notes',
];

/// Every foreign key between synced tables (the server has them all;
/// `transactions.recurring_rule_id` has none, as in Drift).
const List<SyncForeignKey> syncForeignKeys = [
  SyncForeignKey('categories', 'parent_id', 'categories'),
  SyncForeignKey('income_sources', 'default_payer_id', 'counterparties'),
  SyncForeignKey('income_sources', 'default_account_id', 'accounts'),
  SyncForeignKey('income_sources', 'default_category_id', 'categories'),
  SyncForeignKey('recurring_rules', 'account_id', 'accounts'),
  SyncForeignKey('recurring_rules', 'to_account_id', 'accounts'),
  SyncForeignKey('recurring_rules', 'category_id', 'categories'),
  SyncForeignKey('recurring_rules', 'income_source_id', 'income_sources'),
  SyncForeignKey('recurring_rules', 'counterparty_id', 'counterparties'),
  SyncForeignKey('transactions', 'account_id', 'accounts'),
  SyncForeignKey('transactions', 'to_account_id', 'accounts'),
  SyncForeignKey('transactions', 'category_id', 'categories'),
  SyncForeignKey('transactions', 'income_source_id', 'income_sources'),
  SyncForeignKey('transactions', 'counterparty_id', 'counterparties'),
  SyncForeignKey('transactions', 'loan_id', 'loans'),
  SyncForeignKey('transactions', 'online_purchase_id', 'online_purchases'),
  SyncForeignKey('transaction_tags', 'transaction_id', 'transactions'),
  SyncForeignKey('transaction_tags', 'tag_id', 'tags'),
  SyncForeignKey('loans', 'counterparty_id', 'counterparties'),
  SyncForeignKey('loans', 'account_id', 'accounts'),
  SyncForeignKey('loans', 'payment_account_id', 'accounts'),
  SyncForeignKey('loans', 'card_account_id', 'accounts'),
  SyncForeignKey('loans', 'disbursement_account_id', 'accounts'),
  SyncForeignKey('loan_installments', 'loan_id', 'loans'),
  SyncForeignKey('loan_payments', 'loan_id', 'loans'),
  SyncForeignKey('loan_payments', 'installment_id', 'loan_installments'),
  SyncForeignKey('loan_payments', 'principal_tx_id', 'transactions'),
  SyncForeignKey('loan_payments', 'interest_tx_id', 'transactions'),
  SyncForeignKey('loan_payments', 'fee_tx_id', 'transactions'),
  SyncForeignKey('loan_payments', 'insurance_tx_id', 'transactions'),
  SyncForeignKey('loan_rate_changes', 'loan_id', 'loans'),
  SyncForeignKey('loan_insurances', 'loan_id', 'loans'),
  SyncForeignKey('loan_guarantees', 'loan_id', 'loans'),
  SyncForeignKey('loan_guarantees', 'account_id', 'accounts'),
  SyncForeignKey('savings_profiles', 'account_id', 'accounts'),
  SyncForeignKey('savings_profiles', 'payout_account_id', 'accounts'),
  SyncForeignKey('savings_rates', 'account_id', 'accounts'),
  SyncForeignKey('savings_goals', 'account_id', 'accounts'),
  SyncForeignKey('goal_contributions', 'goal_id', 'savings_goals'),
  SyncForeignKey('goal_contributions', 'transaction_id', 'transactions'),
  SyncForeignKey('online_purchases', 'courier_id', 'couriers'),
  SyncForeignKey('online_purchases', 'product_loan_id', 'loans'),
  SyncForeignKey('card_statement_notes', 'account_id', 'accounts'),
];

/// Unique keys other than `id`, without the leading `user_id` the server
/// adds. The local `idx_installment_seq` is non-partial and covers
/// `(loan_id, seq)` only, while the server key is unique
/// `(user_id, loan_id, seq)`: equivalent in a one-account local database. A row with a null in any key column never collides (SQL semantics).
const Map<String, List<List<String>>> naturalKeys = {
  'user_settings': [
    ['user_id'],
  ],
  'transactions': [
    ['recurring_rule_id', 'recurring_due_on'],
    ['online_purchase_id', 'purchase_role'],
  ],
  'loan_installments': [
    ['loan_id', 'seq'],
  ],
  'loan_rate_changes': [
    ['loan_id', 'effective_on'],
  ],
  'loan_guarantees': [
    ['loan_id', 'account_id'],
  ],
  'savings_profiles': [
    ['account_id'],
  ],
  'savings_rates': [
    ['account_id', 'effective_on'],
  ],
  'goal_contributions': [
    ['goal_id', 'transaction_id'],
  ],
  'card_statement_notes': [
    ['account_id', 'statement_on'],
  ],
};

/// Live-only natural keys that are only a link of a row that means something by
/// itself: an expense linked to an online purchase is still an expense
/// without it. A row the server knows that loses such a key is unlinked,
/// never deleted.
const Map<String, List<List<String>>> linkNaturalKeys = {
  'transactions': [
    ['online_purchase_id', 'purchase_role'],
  ],
};

/// Natural keys whose server index is not partial: soft-deleted rows keep the
/// key taken (a deleted generated transaction is never generated again).
/// Every other key only binds live rows (`deleted_at is null`).
const Map<String, List<List<String>>> tombstoneNaturalKeys = {
  'user_settings': [
    ['user_id'],
  ],
  'transactions': [
    ['recurring_rule_id', 'recurring_due_on'],
  ],
  'loan_installments': [
    ['loan_id', 'seq'],
  ],
};
