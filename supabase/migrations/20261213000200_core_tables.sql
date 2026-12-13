-- Core syncable tables (ARCHITECTURE §4.1, §4.2, §5.2, §5.3), mirroring the
-- Drift schema in lib/core/db/tables.dart and lib/core/db/indexes.drift.
-- Money is bigint in minor units, |amount| <= 10^15. Rates are bigint (e8 or bp).
-- Foreign keys between rows are "on delete restrict" (deletion is logical).
-- transactions.loan_id and transactions.online_purchase_id get their foreign
-- keys (and owner checks) in the next migration, with loans and online_purchases.
-- transactions.recurring_rule_id has no foreign key, as in Drift.

-- ---------------------------------------------------------------------------
-- user_settings
-- ---------------------------------------------------------------------------
create table public.user_settings (
  id uuid primary key,
  user_id uuid not null unique references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  base_currency text not null check (base_currency ~ '^[A-Z]{3}$'),
  secondary_currencies text not null default '[]',
  locale text not null default 'es',
  first_day_of_week bigint not null default 1,
  theme_mode text not null default 'system'
    check (theme_mode in ('system', 'light', 'dark')),
  customs_threshold_minor bigint not null default 20000
    check (customs_threshold_minor between 0 and 1000000000000000),
  customs_itbis_bp bigint not null default 1800 check (customs_itbis_bp between 0 and 10000),
  customs_duty_bp bigint not null default 2000 check (customs_duty_bp between 0 and 10000)
);

create index idx_user_settings_sync on public.user_settings (server_updated_at);

create trigger trg_user_settings_sync before insert or update on public.user_settings
  for each row execute function public.sync_guard();

alter table public.user_settings enable row level security;
alter table public.user_settings force row level security;
create policy user_settings_select on public.user_settings
  for select to authenticated using ((select auth.uid()) = user_id);
create policy user_settings_insert on public.user_settings
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy user_settings_update on public.user_settings
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.user_settings from anon;

-- ---------------------------------------------------------------------------
-- accounts
-- ---------------------------------------------------------------------------
create table public.accounts (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  name text not null check (char_length(name) between 1 and 80),
  type text not null check (type in (
    'cash', 'checking', 'savings', 'creditCard', 'investment', 'piggyBank',
    'loanPayable', 'loanReceivable'
  )),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  opening_balance_minor bigint not null default 0
    check (abs(opening_balance_minor) <= 1000000000000000),
  opening_date date not null,
  credit_limit_minor bigint
    check (credit_limit_minor is null or credit_limit_minor between 0 and 1000000000000000),
  statement_day bigint check (statement_day between 1 and 31),
  payment_due_day bigint check (payment_due_day between 1 and 31),
  institution text check (char_length(institution) <= 80),
  last4 text check (char_length(last4) = 4),
  color_token text not null default 'forest',
  icon text,
  include_in_net_worth boolean not null default true,
  is_archived boolean not null default false,
  sort_order bigint not null default 0
);

create index idx_accounts_user_sync on public.accounts (user_id, server_updated_at);
create index idx_accounts_type on public.accounts (type);

create trigger trg_accounts_sync before insert or update on public.accounts
  for each row execute function public.sync_guard();

alter table public.accounts enable row level security;
alter table public.accounts force row level security;
create policy accounts_select on public.accounts
  for select to authenticated using ((select auth.uid()) = user_id);
create policy accounts_insert on public.accounts
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy accounts_update on public.accounts
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.accounts from anon;

-- ---------------------------------------------------------------------------
-- categories
-- ---------------------------------------------------------------------------
create table public.categories (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  parent_id uuid references public.categories (id) on delete restrict,
  kind text not null check (kind in ('income', 'expense')),
  name text not null check (char_length(name) between 1 and 60),
  icon text,
  color_token text not null default 'slate',
  is_archived boolean not null default false,
  sort_order bigint not null default 0
);

create index idx_categories_user_sync on public.categories (user_id, server_updated_at);
create index idx_categories_kind on public.categories (kind);
create index idx_categories_parent on public.categories (parent_id);

create trigger trg_categories_owner before insert or update on public.categories
  for each row execute function public.assert_same_owner('parent_id', 'categories');
create trigger trg_categories_sync before insert or update on public.categories
  for each row execute function public.sync_guard();

alter table public.categories enable row level security;
alter table public.categories force row level security;
create policy categories_select on public.categories
  for select to authenticated using ((select auth.uid()) = user_id);
create policy categories_insert on public.categories
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy categories_update on public.categories
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.categories from anon;

-- ---------------------------------------------------------------------------
-- counterparties
-- ---------------------------------------------------------------------------
create table public.counterparties (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  name text not null check (char_length(name) between 1 and 80),
  type text not null check (type in ('merchant', 'payer', 'person', 'institution')),
  notes text check (char_length(notes) <= 500)
);

create index idx_counterparties_user_sync on public.counterparties (user_id, server_updated_at);

create trigger trg_counterparties_sync before insert or update on public.counterparties
  for each row execute function public.sync_guard();

alter table public.counterparties enable row level security;
alter table public.counterparties force row level security;
create policy counterparties_select on public.counterparties
  for select to authenticated using ((select auth.uid()) = user_id);
create policy counterparties_insert on public.counterparties
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy counterparties_update on public.counterparties
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.counterparties from anon;

-- ---------------------------------------------------------------------------
-- income_sources
-- ---------------------------------------------------------------------------
create table public.income_sources (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  name text not null check (char_length(name) between 1 and 80),
  kind text not null check (kind in (
    'salary', 'rental', 'freelance', 'sales', 'commission', 'dividend',
    'interest', 'refund', 'gift', 'other'
  )),
  default_payer_id uuid references public.counterparties (id) on delete restrict,
  default_account_id uuid references public.accounts (id) on delete restrict,
  default_category_id uuid references public.categories (id) on delete restrict,
  notes text check (char_length(notes) <= 500),
  is_archived boolean not null default false
);

create index idx_income_sources_user_sync on public.income_sources (user_id, server_updated_at);
create index idx_income_sources_payer on public.income_sources (default_payer_id);
create index idx_income_sources_account on public.income_sources (default_account_id);
create index idx_income_sources_category on public.income_sources (default_category_id);

create trigger trg_income_sources_owner before insert or update on public.income_sources
  for each row execute function public.assert_same_owner(
    'default_payer_id', 'counterparties',
    'default_account_id', 'accounts',
    'default_category_id', 'categories'
  );
create trigger trg_income_sources_sync before insert or update on public.income_sources
  for each row execute function public.sync_guard();

alter table public.income_sources enable row level security;
alter table public.income_sources force row level security;
create policy income_sources_select on public.income_sources
  for select to authenticated using ((select auth.uid()) = user_id);
create policy income_sources_insert on public.income_sources
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy income_sources_update on public.income_sources
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.income_sources from anon;

-- ---------------------------------------------------------------------------
-- tags
-- ---------------------------------------------------------------------------
create table public.tags (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  name text not null check (char_length(name) between 1 and 40),
  color_token text not null default 'slate'
);

create index idx_tags_user_sync on public.tags (user_id, server_updated_at);

create trigger trg_tags_sync before insert or update on public.tags
  for each row execute function public.sync_guard();

alter table public.tags enable row level security;
alter table public.tags force row level security;
create policy tags_select on public.tags
  for select to authenticated using ((select auth.uid()) = user_id);
create policy tags_insert on public.tags
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy tags_update on public.tags
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.tags from anon;

-- ---------------------------------------------------------------------------
-- recurring_rules
-- ---------------------------------------------------------------------------
create table public.recurring_rules (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  name text not null check (char_length(name) between 1 and 80),
  kind text not null check (kind in ('income', 'expense', 'transfer')),
  account_id uuid not null references public.accounts (id) on delete restrict,
  to_account_id uuid references public.accounts (id) on delete restrict,
  amount_minor bigint not null check (amount_minor between 1 and 1000000000000000),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  to_amount_minor bigint check (abs(to_amount_minor) <= 1000000000000000),
  category_id uuid references public.categories (id) on delete restrict,
  income_source_id uuid references public.income_sources (id) on delete restrict,
  counterparty_id uuid references public.counterparties (id) on delete restrict,
  payment_method text check (payment_method in (
    'cash', 'debitCard', 'creditCard', 'bankTransfer', 'check', 'mobile', 'other'
  )),
  description text not null default '' check (char_length(description) <= 120),
  note text check (char_length(note) <= 1000),
  frequency text not null check (frequency in ('daily', 'weekly', 'monthly', 'yearly')),
  "interval" bigint not null check ("interval" >= 1),
  by_month_day bigint
    check (by_month_day is null or by_month_day = -1 or by_month_day between 1 and 31),
  start_on date not null,
  end_on date,
  max_occurrences bigint check (max_occurrences is null or max_occurrences >= 1),
  occurrence_count bigint not null default 0 check (occurrence_count >= 0),
  next_due_on date,
  mode text not null check (mode in ('autoPost', 'ask')),
  status text not null default 'active' check (status in ('active', 'paused', 'ended')),
  constraint recurring_rules_transfer_check check (
    (kind = 'transfer' and to_account_id is not null and to_account_id <> account_id)
    or (kind <> 'transfer' and to_account_id is null)
  ),
  constraint recurring_rules_to_amount_check check (
    to_amount_minor is null or (kind = 'transfer' and to_amount_minor > 0)
  ),
  constraint recurring_rules_income_source_check check (
    income_source_id is null or kind = 'income'
  )
);

create index idx_recurring_rules_user_sync on public.recurring_rules (user_id, server_updated_at);
create index idx_rules_due on public.recurring_rules (status, next_due_on);
create index idx_rules_account on public.recurring_rules (account_id);
create index idx_rules_to_account on public.recurring_rules (to_account_id);
create index idx_rules_category on public.recurring_rules (category_id);
create index idx_rules_income_source on public.recurring_rules (income_source_id);
create index idx_rules_counterparty on public.recurring_rules (counterparty_id);

create trigger trg_recurring_rules_owner before insert or update on public.recurring_rules
  for each row execute function public.assert_same_owner(
    'account_id', 'accounts',
    'to_account_id', 'accounts',
    'category_id', 'categories',
    'income_source_id', 'income_sources',
    'counterparty_id', 'counterparties'
  );
create trigger trg_recurring_rules_sync before insert or update on public.recurring_rules
  for each row execute function public.sync_guard();

alter table public.recurring_rules enable row level security;
alter table public.recurring_rules force row level security;
create policy recurring_rules_select on public.recurring_rules
  for select to authenticated using ((select auth.uid()) = user_id);
create policy recurring_rules_insert on public.recurring_rules
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy recurring_rules_update on public.recurring_rules
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.recurring_rules from anon;

-- ---------------------------------------------------------------------------
-- transactions
-- ---------------------------------------------------------------------------
create table public.transactions (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  kind text not null check (kind in ('income', 'expense', 'transfer', 'adjustment')),
  status text not null default 'cleared' check (status in ('cleared', 'pending')),
  occurred_at bigint not null,
  occurred_on date not null,
  account_id uuid not null references public.accounts (id) on delete restrict,
  amount_minor bigint not null check (abs(amount_minor) <= 1000000000000000),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  to_account_id uuid references public.accounts (id) on delete restrict,
  to_amount_minor bigint check (abs(to_amount_minor) <= 1000000000000000),
  to_currency_code text check (to_currency_code ~ '^[A-Z]{3}$'),
  fx_rate_e8 bigint not null check (fx_rate_e8 > 0),
  base_amount_minor bigint not null check (abs(base_amount_minor) <= 1000000000000000),
  category_id uuid references public.categories (id) on delete restrict,
  income_source_id uuid references public.income_sources (id) on delete restrict,
  counterparty_id uuid references public.counterparties (id) on delete restrict,
  payment_method text check (payment_method in (
    'cash', 'debitCard', 'creditCard', 'bankTransfer', 'check', 'mobile', 'other'
  )),
  description text not null default '' check (char_length(description) <= 120),
  note text check (char_length(note) <= 1000),
  receipt_ref text,
  origin text not null default 'manual' check (origin in (
    'manual', 'recurring', 'importCsv', 'importJson', 'paste', 'email', 'ai'
  )),
  external_ref text,
  recurring_rule_id uuid,
  recurring_due_on date,
  loan_id uuid,
  online_purchase_id uuid,
  purchase_role text check (purchase_role in ('product', 'courier', 'taxes')),
  constraint transactions_amount_check check (
    (kind = 'adjustment' and amount_minor <> 0)
    or (kind <> 'adjustment' and amount_minor > 0)
  ),
  constraint transactions_transfer_check check (
    (kind = 'transfer' and to_account_id is not null and to_account_id <> account_id
      and to_amount_minor > 0 and to_currency_code is not null)
    or (kind <> 'transfer' and to_account_id is null and to_amount_minor is null)
  ),
  constraint transactions_income_source_check check (
    income_source_id is null or kind = 'income'
  ),
  constraint transactions_purchase_pair_check check (
    (online_purchase_id is null) = (purchase_role is null)
  )
);

create index idx_transactions_user_sync on public.transactions (user_id, server_updated_at);
create index idx_tx_account_date on public.transactions (account_id, occurred_on);
create index idx_tx_to_account on public.transactions (to_account_id);
create index idx_tx_kind_date on public.transactions (kind, occurred_on);
create index idx_tx_category on public.transactions (category_id);
create index idx_tx_income_source on public.transactions (income_source_id);
create index idx_tx_counterparty on public.transactions (counterparty_id);
create index idx_tx_loan on public.transactions (loan_id);
create index idx_tx_online_purchase on public.transactions (online_purchase_id);
create unique index idx_tx_recurring_occurrence
  on public.transactions (recurring_rule_id, recurring_due_on);
create unique index idx_tx_purchase_role
  on public.transactions (online_purchase_id, purchase_role)
  where deleted_at is null and online_purchase_id is not null;

create trigger trg_transactions_owner before insert or update on public.transactions
  for each row execute function public.assert_same_owner(
    'account_id', 'accounts',
    'to_account_id', 'accounts',
    'category_id', 'categories',
    'income_source_id', 'income_sources',
    'counterparty_id', 'counterparties'
  );
create trigger trg_transactions_sync before insert or update on public.transactions
  for each row execute function public.sync_guard();

alter table public.transactions enable row level security;
alter table public.transactions force row level security;
create policy transactions_select on public.transactions
  for select to authenticated using ((select auth.uid()) = user_id);
create policy transactions_insert on public.transactions
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy transactions_update on public.transactions
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.transactions from anon;

-- ---------------------------------------------------------------------------
-- transaction_tags
-- ---------------------------------------------------------------------------
create table public.transaction_tags (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  transaction_id uuid not null references public.transactions (id) on delete restrict,
  tag_id uuid not null references public.tags (id) on delete restrict
);

create index idx_transaction_tags_user_sync on public.transaction_tags (user_id, server_updated_at);
create index idx_tx_tags_tx on public.transaction_tags (transaction_id);
create index idx_tx_tags_tag on public.transaction_tags (tag_id);

create trigger trg_transaction_tags_owner before insert or update on public.transaction_tags
  for each row execute function public.assert_same_owner(
    'transaction_id', 'transactions',
    'tag_id', 'tags'
  );
create trigger trg_transaction_tags_sync before insert or update on public.transaction_tags
  for each row execute function public.sync_guard();

alter table public.transaction_tags enable row level security;
alter table public.transaction_tags force row level security;
create policy transaction_tags_select on public.transaction_tags
  for select to authenticated using ((select auth.uid()) = user_id);
create policy transaction_tags_insert on public.transaction_tags
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy transaction_tags_update on public.transaction_tags
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.transaction_tags from anon;

-- ---------------------------------------------------------------------------
-- exchange_rates
-- ---------------------------------------------------------------------------
create table public.exchange_rates (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  from_currency text not null check (from_currency ~ '^[A-Z]{3}$'),
  to_currency text not null check (to_currency ~ '^[A-Z]{3}$'),
  rate_e8 bigint not null check (rate_e8 > 0),
  effective_on date not null,
  source text not null default 'manual' check (source in ('manual', 'import'))
);

create index idx_exchange_rates_user_sync on public.exchange_rates (user_id, server_updated_at);
create index idx_fx_pair_date on public.exchange_rates (from_currency, to_currency, effective_on);

create trigger trg_exchange_rates_sync before insert or update on public.exchange_rates
  for each row execute function public.sync_guard();

alter table public.exchange_rates enable row level security;
alter table public.exchange_rates force row level security;
create policy exchange_rates_select on public.exchange_rates
  for select to authenticated using ((select auth.uid()) = user_id);
create policy exchange_rates_insert on public.exchange_rates
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy exchange_rates_update on public.exchange_rates
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.exchange_rates from anon;
