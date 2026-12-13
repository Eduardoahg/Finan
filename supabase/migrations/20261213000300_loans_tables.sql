-- Loan tables (ARCHITECTURE §4.2, §5.2, §5.3), mirroring the Drift schema in
-- lib/core/db/tables.dart and lib/core/db/indexes.drift.
-- Money is bigint in minor units, |amount| <= 10^15. Rates are bigint in bp.
-- Foreign keys between rows are "on delete restrict" (deletion is logical).
-- Unique indexes lead with user_id, so users never collide with each other.
-- Also: transactions.loan_id gets its foreign key and joins the owner check.

-- ---------------------------------------------------------------------------
-- loans
-- ---------------------------------------------------------------------------
create table public.loans (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  name text not null check (char_length(name) between 1 and 80),
  direction text not null check (direction in ('payable', 'receivable')),
  counterparty_id uuid references public.counterparties (id) on delete restrict,
  account_id uuid not null references public.accounts (id) on delete restrict,
  payment_account_id uuid references public.accounts (id) on delete restrict,
  principal_minor bigint not null check (principal_minor between 1 and 1000000000000000),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  interest_rate_bp bigint not null check (interest_rate_bp between 0 and 1000000),
  interest_method text not null
    check (interest_method in ('none', 'flat', 'french', 'interestOnly')),
  rate_entry text not null default 'annual' check (rate_entry in ('annual', 'perPeriod')),
  closing_cost_minor bigint not null default 0
    check (closing_cost_minor between 0 and 1000000000000000),
  late_fee_kind text not null default 'none'
    check (late_fee_kind in ('none', 'percent', 'fixed')),
  late_fee_bp bigint not null default 0 check (late_fee_bp between 0 and 10000),
  late_fee_minor bigint not null default 0
    check (late_fee_minor between 0 and 1000000000000000),
  late_grace_days bigint not null default 0 check (late_grace_days between 0 and 60),
  prepay_penalty_bp bigint not null default 0 check (prepay_penalty_bp between 0 and 10000),
  prepay_penalty_months bigint check (prepay_penalty_months between 1 and 600),
  collateral_kind text not null default 'none'
    check (collateral_kind in ('none', 'property', 'vehicle', 'savings', 'other')),
  collateral_note text check (char_length(collateral_note) <= 200),
  start_on date not null,
  term_count bigint check (term_count between 1 and 600),
  frequency text not null check (frequency in ('weekly', 'biweekly', 'monthly', 'custom')),
  interval_days bigint check (interval_days between 1 and 366),
  first_due_on date,
  status text not null default 'active' check (status in ('active', 'paid', 'writtenOff')),
  notes text check (char_length(notes) <= 1000),
  card_account_id uuid references public.accounts (id) on delete restrict,
  card_plan_kind text
    check (card_plan_kind in ('extraFinancing', 'installmentPurchase')),
  disbursement_account_id uuid references public.accounts (id) on delete restrict,
  constraint loans_card_plan_pair_check check (
    (card_account_id is null) = (card_plan_kind is null)
  ),
  constraint loans_card_plan_payable_check check (
    card_plan_kind is null or direction = 'payable'
  ),
  constraint loans_term_method_check check (
    term_count is not null or interest_method in ('none', 'interestOnly')
  ),
  constraint loans_interest_only_term_check check (
    term_count is null or interest_method <> 'interestOnly'
  ),
  constraint loans_interest_only_rate_check check (
    interest_method <> 'interestOnly' or interest_rate_bp > 0
  ),
  constraint loans_late_fee_percent_check check (
    late_fee_kind <> 'percent' or late_fee_bp > 0
  ),
  constraint loans_late_fee_fixed_check check (
    late_fee_kind <> 'fixed' or late_fee_minor > 0
  ),
  constraint loans_custom_interval_check check (
    (frequency = 'custom') = (interval_days is not null)
  )
);

create index idx_loans_user_sync on public.loans (user_id, server_updated_at);
create index idx_loans_status on public.loans (status);
create index idx_loans_counterparty on public.loans (counterparty_id);
create index idx_loans_account on public.loans (account_id);
create index idx_loans_payment_account on public.loans (payment_account_id);
create index idx_loans_card_account on public.loans (card_account_id);
create index idx_loans_disbursement_account on public.loans (disbursement_account_id);

create trigger trg_loans_owner before insert or update on public.loans
  for each row execute function public.assert_same_owner(
    'counterparty_id', 'counterparties',
    'account_id', 'accounts',
    'payment_account_id', 'accounts',
    'card_account_id', 'accounts',
    'disbursement_account_id', 'accounts'
  );
create trigger trg_loans_sync before insert or update on public.loans
  for each row execute function public.sync_guard();

alter table public.loans enable row level security;
alter table public.loans force row level security;
create policy loans_select on public.loans
  for select to authenticated using ((select auth.uid()) = user_id);
create policy loans_insert on public.loans
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy loans_update on public.loans
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.loans from anon;
revoke delete, truncate, references, trigger on public.loans from authenticated;

-- ---------------------------------------------------------------------------
-- loan_installments
-- ---------------------------------------------------------------------------
create table public.loan_installments (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  loan_id uuid not null references public.loans (id) on delete restrict,
  seq bigint not null check (seq >= 1),
  due_on date not null,
  principal_minor bigint not null check (principal_minor between 0 and 1000000000000000),
  interest_minor bigint not null check (interest_minor between 0 and 1000000000000000),
  fee_minor bigint not null default 0 check (fee_minor between 0 and 1000000000000000),
  insurance_minor bigint not null default 0
    check (insurance_minor between 0 and 1000000000000000),
  paid_minor bigint not null default 0 check (paid_minor between 0 and 1000000000000000),
  status text not null default 'due' check (status in ('due', 'partial', 'paid', 'skipped')),
  auto_post_skipped boolean not null default false
);

create index idx_loan_installments_user_sync
  on public.loan_installments (user_id, server_updated_at);
create unique index idx_installment_seq on public.loan_installments (user_id, loan_id, seq);
create index idx_installment_due on public.loan_installments (status, due_on);
create index idx_installments_loan on public.loan_installments (loan_id);

create trigger trg_loan_installments_owner before insert or update on public.loan_installments
  for each row execute function public.assert_same_owner('loan_id', 'loans');
create trigger trg_loan_installments_sync before insert or update on public.loan_installments
  for each row execute function public.sync_guard();

alter table public.loan_installments enable row level security;
alter table public.loan_installments force row level security;
create policy loan_installments_select on public.loan_installments
  for select to authenticated using ((select auth.uid()) = user_id);
create policy loan_installments_insert on public.loan_installments
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy loan_installments_update on public.loan_installments
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.loan_installments from anon;
revoke delete, truncate, references, trigger on public.loan_installments from authenticated;

-- ---------------------------------------------------------------------------
-- loan_payments
-- ---------------------------------------------------------------------------
create table public.loan_payments (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  loan_id uuid not null references public.loans (id) on delete restrict,
  installment_id uuid references public.loan_installments (id) on delete restrict,
  paid_on date not null,
  principal_tx_id uuid references public.transactions (id) on delete restrict,
  interest_tx_id uuid references public.transactions (id) on delete restrict,
  fee_tx_id uuid references public.transactions (id) on delete restrict,
  insurance_tx_id uuid references public.transactions (id) on delete restrict,
  kind text not null check (kind in (
    'installment', 'extra', 'disbursement', 'writeOff', 'closingCost'
  )),
  principal_minor bigint not null default 0
    check (principal_minor between 0 and 1000000000000000),
  interest_minor bigint not null default 0
    check (interest_minor between 0 and 1000000000000000),
  fee_minor bigint not null default 0 check (fee_minor between 0 and 1000000000000000),
  insurance_minor bigint not null default 0
    check (insurance_minor between 0 and 1000000000000000)
);

create index idx_loan_payments_user_sync on public.loan_payments (user_id, server_updated_at);
create index idx_loan_payments_loan on public.loan_payments (loan_id);
create index idx_loan_payments_installment on public.loan_payments (installment_id);
create index idx_loan_payments_principal_tx on public.loan_payments (principal_tx_id);
create index idx_loan_payments_interest_tx on public.loan_payments (interest_tx_id);
create index idx_loan_payments_fee_tx on public.loan_payments (fee_tx_id);
create index idx_loan_payments_insurance_tx on public.loan_payments (insurance_tx_id);

create trigger trg_loan_payments_owner before insert or update on public.loan_payments
  for each row execute function public.assert_same_owner(
    'loan_id', 'loans',
    'installment_id', 'loan_installments',
    'principal_tx_id', 'transactions',
    'interest_tx_id', 'transactions',
    'fee_tx_id', 'transactions',
    'insurance_tx_id', 'transactions'
  );
create trigger trg_loan_payments_sync before insert or update on public.loan_payments
  for each row execute function public.sync_guard();

alter table public.loan_payments enable row level security;
alter table public.loan_payments force row level security;
create policy loan_payments_select on public.loan_payments
  for select to authenticated using ((select auth.uid()) = user_id);
create policy loan_payments_insert on public.loan_payments
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy loan_payments_update on public.loan_payments
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.loan_payments from anon;
revoke delete, truncate, references, trigger on public.loan_payments from authenticated;

-- ---------------------------------------------------------------------------
-- loan_rate_changes
-- ---------------------------------------------------------------------------
create table public.loan_rate_changes (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  loan_id uuid not null references public.loans (id) on delete restrict,
  effective_on date not null,
  rate_bp bigint not null check (rate_bp between 0 and 1000000)
);

create index idx_loan_rate_changes_user_sync
  on public.loan_rate_changes (user_id, server_updated_at);
create unique index idx_loan_rate_change_day
  on public.loan_rate_changes (user_id, loan_id, effective_on)
  where deleted_at is null;
create index idx_loan_rate_changes_loan on public.loan_rate_changes (loan_id);

create trigger trg_loan_rate_changes_owner before insert or update on public.loan_rate_changes
  for each row execute function public.assert_same_owner('loan_id', 'loans');
create trigger trg_loan_rate_changes_sync before insert or update on public.loan_rate_changes
  for each row execute function public.sync_guard();

alter table public.loan_rate_changes enable row level security;
alter table public.loan_rate_changes force row level security;
create policy loan_rate_changes_select on public.loan_rate_changes
  for select to authenticated using ((select auth.uid()) = user_id);
create policy loan_rate_changes_insert on public.loan_rate_changes
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy loan_rate_changes_update on public.loan_rate_changes
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.loan_rate_changes from anon;
revoke delete, truncate, references, trigger on public.loan_rate_changes from authenticated;

-- ---------------------------------------------------------------------------
-- loan_insurances
-- ---------------------------------------------------------------------------
create table public.loan_insurances (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  loan_id uuid not null references public.loans (id) on delete restrict,
  kind text not null check (kind in ('life', 'fire', 'vehicle', 'other')),
  label text check (char_length(label) <= 60),
  amount_minor bigint not null check (amount_minor between 1 and 1000000000000000),
  effective_on date not null,
  ends_on date,
  constraint loan_insurances_period_check check (ends_on is null or ends_on > effective_on)
);

create index idx_loan_insurances_user_sync
  on public.loan_insurances (user_id, server_updated_at);
create index idx_loan_insurances_loan on public.loan_insurances (loan_id);

create trigger trg_loan_insurances_owner before insert or update on public.loan_insurances
  for each row execute function public.assert_same_owner('loan_id', 'loans');
create trigger trg_loan_insurances_sync before insert or update on public.loan_insurances
  for each row execute function public.sync_guard();

alter table public.loan_insurances enable row level security;
alter table public.loan_insurances force row level security;
create policy loan_insurances_select on public.loan_insurances
  for select to authenticated using ((select auth.uid()) = user_id);
create policy loan_insurances_insert on public.loan_insurances
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy loan_insurances_update on public.loan_insurances
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.loan_insurances from anon;
revoke delete, truncate, references, trigger on public.loan_insurances from authenticated;

-- ---------------------------------------------------------------------------
-- loan_guarantees
-- ---------------------------------------------------------------------------
create table public.loan_guarantees (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_updated_at timestamptz not null default now(),
  loan_id uuid not null references public.loans (id) on delete restrict,
  account_id uuid not null references public.accounts (id) on delete restrict,
  amount_minor bigint not null check (amount_minor between 1 and 1000000000000000)
);

create index idx_loan_guarantees_user_sync
  on public.loan_guarantees (user_id, server_updated_at);
create unique index idx_loan_guarantee_account
  on public.loan_guarantees (user_id, loan_id, account_id)
  where deleted_at is null;
create index idx_loan_guarantees_account on public.loan_guarantees (account_id);
create index idx_loan_guarantees_loan on public.loan_guarantees (loan_id);

create trigger trg_loan_guarantees_owner before insert or update on public.loan_guarantees
  for each row execute function public.assert_same_owner(
    'loan_id', 'loans',
    'account_id', 'accounts'
  );
create trigger trg_loan_guarantees_sync before insert or update on public.loan_guarantees
  for each row execute function public.sync_guard();

alter table public.loan_guarantees enable row level security;
alter table public.loan_guarantees force row level security;
create policy loan_guarantees_select on public.loan_guarantees
  for select to authenticated using ((select auth.uid()) = user_id);
create policy loan_guarantees_insert on public.loan_guarantees
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy loan_guarantees_update on public.loan_guarantees
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
revoke all on public.loan_guarantees from anon;
revoke delete, truncate, references, trigger on public.loan_guarantees from authenticated;

-- ---------------------------------------------------------------------------
-- transactions.loan_id -> loans
-- ---------------------------------------------------------------------------
alter table public.transactions
  add constraint transactions_loan_id_fkey
  foreign key (loan_id) references public.loans (id) on delete restrict;

drop trigger trg_transactions_owner on public.transactions;
create trigger trg_transactions_owner before insert or update on public.transactions
  for each row execute function public.assert_same_owner(
    'account_id', 'accounts',
    'to_account_id', 'accounts',
    'category_id', 'categories',
    'income_source_id', 'income_sources',
    'counterparty_id', 'counterparties',
    'recurring_rule_id', 'recurring_rules',
    'loan_id', 'loans'
  );
