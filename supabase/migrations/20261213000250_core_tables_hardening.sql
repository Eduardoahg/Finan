-- Hardening of the core tables (review of 20261213000200_core_tables).
-- 1. Unique indexes on transactions are scoped by owner, so one user can never
--    collide with (or probe for) another user's rows.
-- 2. recurring_rule_id joins the owner check of transactions.
-- 3. authenticated loses privileges it never needs (deletion is logical).

drop index public.idx_tx_recurring_occurrence;
create unique index idx_tx_recurring_occurrence
  on public.transactions (user_id, recurring_rule_id, recurring_due_on);

drop index public.idx_tx_purchase_role;
create unique index idx_tx_purchase_role
  on public.transactions (user_id, online_purchase_id, purchase_role)
  where deleted_at is null and online_purchase_id is not null;

drop trigger trg_transactions_owner on public.transactions;
create trigger trg_transactions_owner before insert or update on public.transactions
  for each row execute function public.assert_same_owner(
    'account_id', 'accounts',
    'to_account_id', 'accounts',
    'category_id', 'categories',
    'income_source_id', 'income_sources',
    'counterparty_id', 'counterparties',
    'recurring_rule_id', 'recurring_rules'
  );

revoke delete, truncate, references, trigger on public.user_settings from authenticated;
revoke delete, truncate, references, trigger on public.accounts from authenticated;
revoke delete, truncate, references, trigger on public.categories from authenticated;
revoke delete, truncate, references, trigger on public.counterparties from authenticated;
revoke delete, truncate, references, trigger on public.income_sources from authenticated;
revoke delete, truncate, references, trigger on public.tags from authenticated;
revoke delete, truncate, references, trigger on public.recurring_rules from authenticated;
revoke delete, truncate, references, trigger on public.transactions from authenticated;
revoke delete, truncate, references, trigger on public.transaction_tags from authenticated;
revoke delete, truncate, references, trigger on public.exchange_rates from authenticated;
