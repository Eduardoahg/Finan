/// SQL expression of an account's balance, for a query that names the
/// account row `a`: opening + income − expense − transfers out + transfers in
/// + adjustments, over live transactions. The one definition shared by every
/// query that shows or derives a balance (accounts, loans, unassigned goal
/// money), so they can never disagree. Static SQL: no values interpolated.
const String accountBalanceSql = '''
a.opening_balance_minor
  + COALESCE((
      SELECT SUM(CASE t.kind
        WHEN 'income' THEN t.amount_minor
        WHEN 'expense' THEN -t.amount_minor
        WHEN 'transfer' THEN -t.amount_minor
        ELSE t.amount_minor END)
      FROM transactions t
      WHERE t.account_id = a.id AND t.deleted_at IS NULL), 0)
  + COALESCE((
      SELECT SUM(t.to_amount_minor)
      FROM transactions t
      WHERE t.to_account_id = a.id AND t.kind = 'transfer'
        AND t.deleted_at IS NULL), 0)''';
