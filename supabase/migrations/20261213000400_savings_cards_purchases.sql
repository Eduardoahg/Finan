-- Savings, goals, card and online purchase tables (ARCHITECTURE §4.2, §5.2,
-- §5.3), mirroring the Drift schema in lib/core/db/tables.dart and
-- lib/core/db/indexes.drift.
-- Money is bigint in minor units, |amount| <= 10^15. Rates are bigint (e8 or bp).
-- Foreign keys between rows are "on delete restrict" (deletion is logical).
-- Unique indexes lead with user_id, so users never collide with each other.
-- Also: transactions.online_purchase_id gets its foreign key and joins the
-- owner check.

-- ---------------------------------------------------------------------------
-- savings_profiles
-- ---------------------------------------------------------------------------
create table public.savings_profiles (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  account_id uuid not null references public.accounts (id) on delete restrict,
  institution text not null
    check (institution in ('bank', 'association', 'cooperative', 'other')),
  kind text not null check (kind in (
    'demand', 'contributions', 'programmed', 'christmas', 'certificate'
  )),
  compounding text not null check (compounding in (
    'none', 'monthly', 'quarterly', 'annual', 'atMaturity'
  )),
  day_count bigint not null default 360 check (day_count in (360, 365)),
  withholding_bp bigint not null default 1000 check (withholding_bp between 0 and 10000),
  locked_until date,
  start_on date,
  term_months bigint check (term_months between 1 and 600),
  maturity_on date,
  auto_renew boolean,
  payout text check (payout in ('reinvest', 'account')),
  payout_account_id uuid references public.accounts (id) on delete restrict,
  early_penalty_bp bigint check (early_penalty_bp between 0 and 10000),
  constraint savings_profiles_certificate_check check (
    (kind = 'certificate') = (start_on is not null and term_months is not null
      and maturity_on is not null and auto_renew is not null and payout is not null
      and early_penalty_bp is not null)
  ),
  constraint savings_profiles_payout_account_check check (
    payout is null or payout <> 'account' or payout_account_id is not null
  ),
  constraint savings_profiles_at_maturity_check check (
    compounding <> 'atMaturity' or kind = 'certificate'
  ),
  constraint savings_profiles_christmas_check check (
    kind <> 'christmas' or compounding = 'none'
  )
);

create index idx_savings_profiles_user_sync
  on public.savings_profiles (user_id, server_updated_at);
create unique index idx_savings_profile_account
  on public.savings_profiles (user_id, account_id)
  where deleted_at is null;
create index idx_savings_profiles_account on public.savings_profiles (account_id);
create index idx_savings_profiles_payout_account on public.savings_profiles (payout_account_id);

create trigger trg_savings_profiles_owner before insert or update on public.savings_profiles
  for each row execute function public.assert_same_owner(
    'account_id', 'accounts',
    'payout_account_id', 'accounts'
  );
create trigger trg_savings_profiles_sync before insert or update on public.savings_profiles
  for each row execute function public.sync_guard();

alter table public.savings_profiles enable row level security;
alter table public.savings_profiles force row level security;
create policy savings_profiles_select on public.savings_profiles
  for select to authenticated using ((select auth.uid()) = user_id);
create policy savings_profiles_insert on public.savings_profiles
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy savings_profiles_update on public.savings_profiles
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.savings_profiles from anon;
revoke delete, truncate, references, trigger on public.savings_profiles from authenticated;

-- ---------------------------------------------------------------------------
-- savings_rates
-- ---------------------------------------------------------------------------
create table public.savings_rates (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  account_id uuid not null references public.accounts (id) on delete restrict,
  rate_bp bigint not null check (rate_bp between 0 and 100000),
  effective_on date not null
);

create index idx_savings_rates_user_sync on public.savings_rates (user_id, server_updated_at);
create unique index idx_savings_rate_day
  on public.savings_rates (user_id, account_id, effective_on)
  where deleted_at is null;
create index idx_savings_rates_account on public.savings_rates (account_id);

create trigger trg_savings_rates_owner before insert or update on public.savings_rates
  for each row execute function public.assert_same_owner('account_id', 'accounts');
create trigger trg_savings_rates_sync before insert or update on public.savings_rates
  for each row execute function public.sync_guard();

alter table public.savings_rates enable row level security;
alter table public.savings_rates force row level security;
create policy savings_rates_select on public.savings_rates
  for select to authenticated using ((select auth.uid()) = user_id);
create policy savings_rates_insert on public.savings_rates
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy savings_rates_update on public.savings_rates
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.savings_rates from anon;
revoke delete, truncate, references, trigger on public.savings_rates from authenticated;

-- ---------------------------------------------------------------------------
-- savings_goals
-- ---------------------------------------------------------------------------
create table public.savings_goals (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  name text not null check (char_length(name) between 1 and 80),
  target_minor bigint not null check (target_minor between 1 and 1000000000000000),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  account_id uuid not null references public.accounts (id) on delete restrict,
  start_on date not null,
  deadline date,
  status text not null default 'active' check (status in ('active', 'achieved', 'archived')),
  achieved_on date,
  color_token text not null default 'slate',
  icon text,
  notes text check (char_length(notes) <= 1000),
  constraint savings_goals_deadline_check check (deadline is null or deadline > start_on)
);

create index idx_savings_goals_user_sync on public.savings_goals (user_id, server_updated_at);
create index idx_goals_account on public.savings_goals (account_id);

create trigger trg_savings_goals_owner before insert or update on public.savings_goals
  for each row execute function public.assert_same_owner('account_id', 'accounts');
create trigger trg_savings_goals_sync before insert or update on public.savings_goals
  for each row execute function public.sync_guard();

alter table public.savings_goals enable row level security;
alter table public.savings_goals force row level security;
create policy savings_goals_select on public.savings_goals
  for select to authenticated using ((select auth.uid()) = user_id);
create policy savings_goals_insert on public.savings_goals
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy savings_goals_update on public.savings_goals
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.savings_goals from anon;
revoke delete, truncate, references, trigger on public.savings_goals from authenticated;

-- ---------------------------------------------------------------------------
-- goal_contributions
-- ---------------------------------------------------------------------------
create table public.goal_contributions (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  goal_id uuid not null references public.savings_goals (id) on delete restrict,
  kind text not null check (kind in ('deposit', 'withdrawal', 'assign', 'release')),
  transaction_id uuid references public.transactions (id) on delete restrict,
  amount_minor bigint not null check (abs(amount_minor) <= 1000000000000000),
  occurred_on date not null,
  constraint goal_contributions_tx_pair_check check (
    (kind in ('deposit', 'withdrawal')) = (transaction_id is not null)
  ),
  constraint goal_contributions_sign_check check (
    (kind in ('deposit', 'assign') and amount_minor > 0)
    or (kind in ('withdrawal', 'release') and amount_minor < 0)
  )
);

create index idx_goal_contributions_user_sync
  on public.goal_contributions (user_id, server_updated_at);
create index idx_goal_contributions_goal on public.goal_contributions (goal_id);
create unique index idx_goal_contribution_tx
  on public.goal_contributions (user_id, goal_id, transaction_id)
  where deleted_at is null and transaction_id is not null;
create index idx_goal_contributions_tx
  on public.goal_contributions (transaction_id)
  where deleted_at is null;

create trigger trg_goal_contributions_owner before insert or update on public.goal_contributions
  for each row execute function public.assert_same_owner(
    'goal_id', 'savings_goals',
    'transaction_id', 'transactions'
  );
create trigger trg_goal_contributions_sync before insert or update on public.goal_contributions
  for each row execute function public.sync_guard();

alter table public.goal_contributions enable row level security;
alter table public.goal_contributions force row level security;
create policy goal_contributions_select on public.goal_contributions
  for select to authenticated using ((select auth.uid()) = user_id);
create policy goal_contributions_insert on public.goal_contributions
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy goal_contributions_update on public.goal_contributions
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.goal_contributions from anon;
revoke delete, truncate, references, trigger on public.goal_contributions from authenticated;

-- ---------------------------------------------------------------------------
-- couriers
-- ---------------------------------------------------------------------------
create table public.couriers (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  name text not null check (char_length(name) between 1 and 60),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  per_lb_minor bigint not null check (per_lb_minor between 0 and 1000000000000000),
  fixed_fee_minor bigint not null check (fixed_fee_minor between 0 and 1000000000000000)
);

create index idx_couriers_user_sync on public.couriers (user_id, server_updated_at);

create trigger trg_couriers_sync before insert or update on public.couriers
  for each row execute function public.sync_guard();

alter table public.couriers enable row level security;
alter table public.couriers force row level security;
create policy couriers_select on public.couriers
  for select to authenticated using ((select auth.uid()) = user_id);
create policy couriers_insert on public.couriers
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy couriers_update on public.couriers
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.couriers from anon;
revoke delete, truncate, references, trigger on public.couriers from authenticated;

-- ---------------------------------------------------------------------------
-- online_purchases
-- ---------------------------------------------------------------------------
create table public.online_purchases (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  name text not null check (char_length(name) between 1 and 80),
  status text not null default 'ordered'
    check (status in ('ordered', 'received', 'cancelled')),
  ordered_on date not null,
  courier_id uuid references public.couriers (id) on delete restrict,
  base_currency text not null check (base_currency ~ '^[A-Z]{3}$'),
  price_usd_minor bigint not null check (price_usd_minor between 0 and 1000000000000000),
  shipping_usd_minor bigint not null
    check (shipping_usd_minor between 0 and 1000000000000000),
  weight_tenths_lb bigint not null check (weight_tenths_lb >= 0),
  duty_bp bigint not null check (duty_bp between 0 and 10000),
  itbis_bp bigint not null check (itbis_bp between 0 and 10000),
  threshold_usd_minor bigint not null
    check (threshold_usd_minor between 0 and 1000000000000000),
  fx_rate_e8 bigint not null check (fx_rate_e8 > 0),
  est_product_minor bigint not null check (est_product_minor between 0 and 1000000000000000),
  est_courier_minor bigint not null check (est_courier_minor between 0 and 1000000000000000),
  est_taxes_minor bigint not null check (est_taxes_minor between 0 and 1000000000000000),
  est_total_minor bigint not null check (est_total_minor between 0 and 1000000000000000),
  product_loan_id uuid references public.loans (id) on delete restrict,
  note text check (char_length(note) <= 500),
  constraint online_purchases_est_sum_check check (
    est_total_minor = est_product_minor + est_courier_minor + est_taxes_minor
  )
);

create index idx_online_purchases_user_sync
  on public.online_purchases (user_id, server_updated_at);
create index idx_online_purchases_courier on public.online_purchases (courier_id);
create index idx_online_purchases_product_loan on public.online_purchases (product_loan_id);

create trigger trg_online_purchases_owner before insert or update on public.online_purchases
  for each row execute function public.assert_same_owner(
    'courier_id', 'couriers',
    'product_loan_id', 'loans'
  );
create trigger trg_online_purchases_sync before insert or update on public.online_purchases
  for each row execute function public.sync_guard();

alter table public.online_purchases enable row level security;
alter table public.online_purchases force row level security;
create policy online_purchases_select on public.online_purchases
  for select to authenticated using ((select auth.uid()) = user_id);
create policy online_purchases_insert on public.online_purchases
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy online_purchases_update on public.online_purchases
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.online_purchases from anon;
revoke delete, truncate, references, trigger on public.online_purchases from authenticated;

-- ---------------------------------------------------------------------------
-- card_statement_notes
-- ---------------------------------------------------------------------------
create table public.card_statement_notes (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  account_id uuid not null references public.accounts (id) on delete restrict,
  statement_on date not null,
  min_payment_minor bigint not null
    check (min_payment_minor between 0 and 1000000000000000)
);

create index idx_card_statement_notes_user_sync
  on public.card_statement_notes (user_id, server_updated_at);
create unique index idx_card_statement_note
  on public.card_statement_notes (user_id, account_id, statement_on)
  where deleted_at is null;
create index idx_card_statement_notes_account on public.card_statement_notes (account_id);

create trigger trg_card_statement_notes_owner before insert or update on public.card_statement_notes
  for each row execute function public.assert_same_owner('account_id', 'accounts');
create trigger trg_card_statement_notes_sync before insert or update on public.card_statement_notes
  for each row execute function public.sync_guard();

alter table public.card_statement_notes enable row level security;
alter table public.card_statement_notes force row level security;
create policy card_statement_notes_select on public.card_statement_notes
  for select to authenticated using ((select auth.uid()) = user_id);
create policy card_statement_notes_insert on public.card_statement_notes
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy card_statement_notes_update on public.card_statement_notes
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.card_statement_notes from anon;
revoke delete, truncate, references, trigger on public.card_statement_notes from authenticated;

-- ---------------------------------------------------------------------------
-- transactions.online_purchase_id -> online_purchases
-- ---------------------------------------------------------------------------
alter table public.transactions
  add constraint transactions_online_purchase_id_fkey
  foreign key (online_purchase_id) references public.online_purchases (id) on delete restrict;

drop trigger trg_transactions_owner on public.transactions;
create trigger trg_transactions_owner before insert or update on public.transactions
  for each row execute function public.assert_same_owner(
    'account_id', 'accounts',
    'to_account_id', 'accounts',
    'category_id', 'categories',
    'income_source_id', 'income_sources',
    'counterparty_id', 'counterparties',
    'recurring_rule_id', 'recurring_rules',
    'loan_id', 'loans',
    'online_purchase_id', 'online_purchases'
  );
