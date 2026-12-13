-- Two-user isolation test for the 23 syncable tables.
-- Runs as ONE script in ONE transaction that ends in ROLLBACK: nothing stays
-- in the database. Any failed check raises '<table>: <case>' and aborts.
-- If every check passes, the last result is 'ISOLATION OK'.
-- How to run: see supabase/tests/README.md.

begin;

-- ---------------------------------------------------------------------------
-- Fixture (as the connector role, which bypasses RLS; triggers still run).
-- User A = a0000000-0000-4000-8000-0000000000aa, user B = b0000000-...-0000000000bb.
-- Row ids are '<first 24 chars of the user id>' || 12-digit row number.
-- Every user gets at least one row in every table, linked to each other.
-- ---------------------------------------------------------------------------
insert into auth.users (instance_id, id, aud, role, email, created_at, updated_at)
values
  ('00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-0000000000aa',
   'authenticated', 'authenticated', 'isolation-a@example.invalid', now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'b0000000-0000-4000-8000-0000000000bb',
   'authenticated', 'authenticated', 'isolation-b@example.invalid', now(), now());

do $$
declare
  u uuid;
  p text;
begin
  foreach u in array array[
    'a0000000-0000-4000-8000-0000000000aa'::uuid,
    'b0000000-0000-4000-8000-0000000000bb'::uuid
  ] loop
    p := substr(u::text, 1, 24);

    insert into public.user_settings (id, user_id, created_at, updated_at, base_currency)
    values ((p || '000000000001')::uuid, u, 1000, 1000, 'DOP');

    insert into public.accounts (id, user_id, created_at, updated_at, name, type, currency_code, opening_date)
    values
      ((p || '000000000002')::uuid, u, 1000, 1000, 'Checking', 'checking', 'DOP', '2026-01-01'),
      ((p || '000000000003')::uuid, u, 1000, 1000, 'Card', 'creditCard', 'DOP', '2026-01-01');

    insert into public.categories (id, user_id, created_at, updated_at, kind, name, parent_id)
    values ((p || '000000000004')::uuid, u, 1000, 1000, 'expense', 'Home', null);
    insert into public.categories (id, user_id, created_at, updated_at, kind, name, parent_id)
    values ((p || '000000000005')::uuid, u, 1000, 1000, 'expense', 'Rent', (p || '000000000004')::uuid);

    insert into public.counterparties (id, user_id, created_at, updated_at, name, type)
    values ((p || '000000000006')::uuid, u, 1000, 1000, 'Shop', 'merchant');

    insert into public.income_sources (id, user_id, created_at, updated_at, name, kind,
      default_account_id, default_payer_id, default_category_id)
    values ((p || '000000000007')::uuid, u, 1000, 1000, 'Salary', 'salary',
      (p || '000000000002')::uuid, (p || '000000000006')::uuid, (p || '000000000004')::uuid);

    insert into public.tags (id, user_id, created_at, updated_at, name)
    values ((p || '000000000008')::uuid, u, 1000, 1000, 'tag');

    insert into public.recurring_rules (id, user_id, created_at, updated_at, name, kind, account_id,
      amount_minor, currency_code, frequency, interval, start_on, mode, category_id, counterparty_id)
    values ((p || '000000000009')::uuid, u, 1000, 1000, 'Rent', 'expense', (p || '000000000002')::uuid,
      100, 'DOP', 'monthly', 1, '2026-01-01', 'ask', (p || '000000000005')::uuid, (p || '000000000006')::uuid);

    insert into public.exchange_rates (id, user_id, created_at, updated_at, from_currency, to_currency,
      rate_e8, effective_on)
    values ((p || '000000000010')::uuid, u, 1000, 1000, 'USD', 'DOP', 6000000000, '2026-01-01');

    insert into public.loans (id, user_id, created_at, updated_at, name, direction, account_id,
      principal_minor, currency_code, interest_rate_bp, interest_method, start_on, frequency, counterparty_id)
    values ((p || '000000000011')::uuid, u, 1000, 1000, 'Loan', 'payable', (p || '000000000002')::uuid,
      1000, 'DOP', 0, 'none', '2026-01-01', 'monthly', (p || '000000000006')::uuid);

    insert into public.couriers (id, user_id, created_at, updated_at, name, currency_code, per_lb_minor, fixed_fee_minor)
    values ((p || '000000000012')::uuid, u, 1000, 1000, 'Courier', 'USD', 300, 0);

    insert into public.online_purchases (id, user_id, created_at, updated_at, name, ordered_on, base_currency,
      price_usd_minor, shipping_usd_minor, weight_tenths_lb, duty_bp, itbis_bp, threshold_usd_minor, fx_rate_e8,
      est_product_minor, est_courier_minor, est_taxes_minor, est_total_minor, courier_id, product_loan_id)
    values ((p || '000000000013')::uuid, u, 1000, 1000, 'Order', '2026-01-01', 'DOP',
      1000, 0, 10, 0, 1800, 20000, 6000000000,
      100, 0, 0, 100, (p || '000000000012')::uuid, (p || '000000000011')::uuid);

    insert into public.transactions (id, user_id, created_at, updated_at, kind, occurred_at, occurred_on,
      account_id, amount_minor, currency_code, fx_rate_e8, base_amount_minor, category_id, counterparty_id,
      loan_id, online_purchase_id, purchase_role, recurring_rule_id)
    values ((p || '000000000014')::uuid, u, 1000, 1000, 'expense', 1000, '2026-01-01',
      (p || '000000000002')::uuid, 100, 'DOP', 100000000, 100, (p || '000000000005')::uuid,
      (p || '000000000006')::uuid, (p || '000000000011')::uuid, (p || '000000000013')::uuid, 'product',
      (p || '000000000009')::uuid);
    insert into public.transactions (id, user_id, created_at, updated_at, kind, occurred_at, occurred_on,
      account_id, amount_minor, currency_code, fx_rate_e8, base_amount_minor, income_source_id)
    values ((p || '000000000015')::uuid, u, 1000, 1000, 'income', 1000, '2026-01-01',
      (p || '000000000002')::uuid, 500, 'DOP', 100000000, 500, (p || '000000000007')::uuid);

    insert into public.transaction_tags (id, user_id, created_at, updated_at, transaction_id, tag_id)
    values ((p || '000000000016')::uuid, u, 1000, 1000, (p || '000000000014')::uuid, (p || '000000000008')::uuid);

    insert into public.loan_installments (id, user_id, created_at, updated_at, loan_id, seq, due_on,
      principal_minor, interest_minor)
    values ((p || '000000000017')::uuid, u, 1000, 1000, (p || '000000000011')::uuid, 1, '2026-02-01', 100, 0);

    insert into public.loan_payments (id, user_id, created_at, updated_at, loan_id, paid_on, kind,
      installment_id, principal_tx_id)
    values ((p || '000000000018')::uuid, u, 1000, 1000, (p || '000000000011')::uuid, '2026-02-01', 'installment',
      (p || '000000000017')::uuid, (p || '000000000014')::uuid);

    insert into public.loan_rate_changes (id, user_id, created_at, updated_at, loan_id, effective_on, rate_bp)
    values ((p || '000000000019')::uuid, u, 1000, 1000, (p || '000000000011')::uuid, '2026-03-01', 100);

    insert into public.loan_insurances (id, user_id, created_at, updated_at, loan_id, kind, amount_minor, effective_on)
    values ((p || '000000000020')::uuid, u, 1000, 1000, (p || '000000000011')::uuid, 'life', 10, '2026-01-01');

    insert into public.loan_guarantees (id, user_id, created_at, updated_at, loan_id, account_id, amount_minor)
    values ((p || '000000000021')::uuid, u, 1000, 1000, (p || '000000000011')::uuid, (p || '000000000003')::uuid, 10);

    insert into public.savings_profiles (id, user_id, created_at, updated_at, account_id, institution, kind, compounding)
    values ((p || '000000000022')::uuid, u, 1000, 1000, (p || '000000000002')::uuid, 'bank', 'demand', 'monthly');

    insert into public.savings_rates (id, user_id, created_at, updated_at, account_id, rate_bp, effective_on)
    values ((p || '000000000023')::uuid, u, 1000, 1000, (p || '000000000002')::uuid, 100, '2026-01-01');

    insert into public.savings_goals (id, user_id, created_at, updated_at, name, target_minor, currency_code,
      account_id, start_on)
    values ((p || '000000000024')::uuid, u, 1000, 1000, 'Goal', 1000, 'DOP', (p || '000000000002')::uuid, '2026-01-01');

    insert into public.goal_contributions (id, user_id, created_at, updated_at, goal_id, kind, amount_minor,
      occurred_on, transaction_id)
    values ((p || '000000000025')::uuid, u, 1000, 1000, (p || '000000000024')::uuid, 'deposit', 100,
      '2026-01-01', (p || '000000000014')::uuid);

    insert into public.card_statement_notes (id, user_id, created_at, updated_at, account_id, statement_on,
      min_payment_minor)
    values ((p || '000000000026')::uuid, u, 1000, 1000, (p || '000000000003')::uuid, '2026-01-25', 0);
  end loop;
end
$$;

-- Fixture sanity and a copy of one row of A per table, stored in
-- transaction-local settings so the authenticated role can read it later.
do $$
declare
  t text;
  n_a bigint;
  n_b bigint;
  row_a jsonb;
begin
  -- The table list below must cover every public table that has user_id.
  select count(*) into n_a
    from information_schema.columns c
    join information_schema.tables tb
      on tb.table_schema = c.table_schema and tb.table_name = c.table_name
   where c.table_schema = 'public' and c.column_name = 'user_id'
     and tb.table_type = 'BASE TABLE';
  if n_a <> 23 then
    raise exception 'setup: % public tables have user_id, the test covers 23', n_a;
  end if;

  -- Only authenticated may execute delete_my_account (the call attempt as
  -- anon would raise 42501 from the null-uid guard too, so check the ACL).
  if has_function_privilege('anon', 'public.delete_my_account()', 'execute') then
    raise exception 'delete_my_account: anon can execute';
  end if;
  if has_function_privilege('public', 'public.delete_my_account()', 'execute') then
    raise exception 'delete_my_account: public can execute';
  end if;
  if not has_function_privilege('authenticated', 'public.delete_my_account()', 'execute') then
    raise exception 'delete_my_account: authenticated cannot execute';
  end if;

  foreach t in array array[
    'user_settings', 'accounts', 'categories', 'counterparties', 'income_sources', 'tags',
    'recurring_rules', 'transactions', 'transaction_tags', 'exchange_rates', 'loans',
    'loan_installments', 'loan_payments', 'loan_rate_changes', 'loan_insurances', 'loan_guarantees',
    'savings_profiles', 'savings_rates', 'savings_goals', 'goal_contributions', 'couriers',
    'online_purchases', 'card_statement_notes'
  ] loop
    execute format('select count(*) from public.%I where user_id = $1', t)
      into n_a using 'a0000000-0000-4000-8000-0000000000aa'::uuid;
    execute format('select count(*) from public.%I where user_id = $1', t)
      into n_b using 'b0000000-0000-4000-8000-0000000000bb'::uuid;
    if n_a = 0 or n_b = 0 then
      raise exception '%: fixture has no rows (a=%, b=%)', t, n_a, n_b;
    end if;
    execute format('select to_jsonb(x) from public.%I x where user_id = $1 order by id limit 1', t)
      into row_a using 'a0000000-0000-4000-8000-0000000000aa'::uuid;
    perform set_config('isotest.' || t, row_a::text, true);
  end loop;
end
$$;

-- ---------------------------------------------------------------------------
-- Per-table checks as B.
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"b0000000-0000-4000-8000-0000000000bb","role":"authenticated"}', true);

do $$
declare
  t text;
  n bigint;
  row_a jsonb;
  probe jsonb;
  state text;
begin
  if auth.uid() is distinct from 'b0000000-0000-4000-8000-0000000000bb'::uuid then
    raise exception 'setup: auth.uid() is not B';
  end if;
  foreach t in array array[
    'user_settings', 'accounts', 'categories', 'counterparties', 'income_sources', 'tags',
    'recurring_rules', 'transactions', 'transaction_tags', 'exchange_rates', 'loans',
    'loan_installments', 'loan_payments', 'loan_rate_changes', 'loan_insurances', 'loan_guarantees',
    'savings_profiles', 'savings_rates', 'savings_goals', 'goal_contributions', 'couriers',
    'online_purchases', 'card_statement_notes'
  ] loop
    row_a := current_setting('isotest.' || t)::jsonb;

    -- B does not see A's rows (and does see its own, so the check is not vacuous).
    execute format('select count(*) from public.%I where user_id = $1', t)
      into n using 'a0000000-0000-4000-8000-0000000000aa'::uuid;
    if n <> 0 then
      raise exception '%: B sees % rows of A', t, n;
    end if;
    execute format('select count(*) from public.%I', t) into n;
    if n = 0 then
      raise exception '%: B does not see its own rows', t;
    end if;

    -- B cannot insert a row with A's user_id.
    probe := row_a || jsonb_build_object('id', gen_random_uuid());
    state := null;
    begin
      execute format('insert into public.%I select * from jsonb_populate_record(null::public.%I, $1)', t, t)
        using probe;
    exception when others then
      state := sqlstate;
    end;
    if state is null then
      raise exception '%: B inserted a row with user_id of A', t;
    elsif state not in ('42501', '23503') then
      raise exception '%: insert with user_id of A failed with unexpected %', t, state;
    end if;

    -- B's update of A's row affects 0 rows.
    execute format('update public.%I set updated_at = updated_at + 1 where id = $1', t)
      using (row_a ->> 'id')::uuid;
    get diagnostics n = row_count;
    if n <> 0 then
      raise exception '%: B updated % rows of A', t, n;
    end if;

    -- Positive control: the same update on B's own row affects exactly 1 row.
    execute format(
      'update public.%I set updated_at = updated_at + 1 where id = '
      '(select id from public.%I where user_id = $1 order by id limit 1)', t, t)
      using auth.uid();
    get diagnostics n = row_count;
    if n <> 1 then
      raise exception '%: B updated % of its own rows, expected 1', t, n;
    end if;

    -- DELETE is denied for authenticated (privilege revoked).
    state := null;
    begin
      execute format('delete from public.%I where user_id = $1', t)
        using 'b0000000-0000-4000-8000-0000000000bb'::uuid;
    exception when insufficient_privilege then
      state := sqlstate;
    end;
    if state is distinct from '42501' then
      raise exception '%: delete is not denied for authenticated', t;
    end if;
  end loop;

  -- assert_same_owner: B cannot create its own transaction on A's account.
  state := null;
  begin
    insert into public.transactions (id, user_id, created_at, updated_at, kind, occurred_at, occurred_on,
      account_id, amount_minor, currency_code, fx_rate_e8, base_amount_minor)
    values (gen_random_uuid(), auth.uid(), 1000, 1000, 'expense', 1000, '2026-01-01',
      'a0000000-0000-4000-8000-000000000002', 100, 'DOP', 100000000, 100);
  exception when others then
    state := sqlstate;
  end;
  if state is distinct from '23503' then
    raise exception 'transactions: B used the account_id of A (state %)', coalesce(state, 'none');
  end if;

  -- RLS INSERT WITH CHECK itself: a table without FKs (no owner trigger), so
  -- nothing but the policy can stop a row with A's user_id. In FK tables
  -- assert_same_owner judges links against new.user_id and fires first (23503).
  state := null;
  begin
    insert into public.tags (id, user_id, created_at, updated_at, name)
    values (gen_random_uuid(), 'a0000000-0000-4000-8000-0000000000aa', 1000, 1000, 'probe');
  exception when others then
    state := sqlstate;
  end;
  if state is distinct from '42501' then
    raise exception 'tags: insert with user_id of A was not stopped by RLS (state %)', coalesce(state, 'none');
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- anon sees 0 rows: reading any table is denied (or returns nothing).
-- ---------------------------------------------------------------------------
reset role;
set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);

do $$
declare
  t text;
  n bigint;
begin
  foreach t in array array[
    'user_settings', 'accounts', 'categories', 'counterparties', 'income_sources', 'tags',
    'recurring_rules', 'transactions', 'transaction_tags', 'exchange_rates', 'loans',
    'loan_installments', 'loan_payments', 'loan_rate_changes', 'loan_insurances', 'loan_guarantees',
    'savings_profiles', 'savings_rates', 'savings_goals', 'goal_contributions', 'couriers',
    'online_purchases', 'card_statement_notes'
  ] loop
    n := 0;
    begin
      execute format('select count(*) from public.%I', t) into n;
    exception when insufficient_privilege then
      n := 0;
    end;
    if n <> 0 then
      raise exception '%: anon sees % rows', t, n;
    end if;
  end loop;

  -- anon cannot call delete_my_account.
  begin
    perform public.delete_my_account();
    raise exception 'delete_my_account: anon could execute it';
  exception when insufficient_privilege then
    null;
  end;
end
$$;

-- ---------------------------------------------------------------------------
-- Single cases as A: immutable columns, stale update, delete_my_account.
-- ---------------------------------------------------------------------------
reset role;
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"a0000000-0000-4000-8000-0000000000aa","role":"authenticated"}', true);

do $$
declare
  acc constant uuid := 'a0000000-0000-4000-8000-000000000002';
  r record;
  n bigint;
begin
  -- Update that changes user_id/id/created_at keeps them as they were.
  update public.accounts
     set user_id = 'b0000000-0000-4000-8000-0000000000bb',
         id = gen_random_uuid(),
         created_at = 9,
         updated_at = 2000,
         name = 'Renamed'
   where id = acc;
  select id, user_id, created_at, updated_at, name into r from public.accounts where id = acc;
  if r.id is null or r.user_id <> auth.uid() or r.created_at <> 1000
     or r.updated_at <> 2000 or r.name <> 'Renamed' then
    raise exception 'accounts: update changed user_id/id/created_at (%)', row_to_json(r);
  end if;

  -- Update with an older updated_at does not change the row (sync_guard).
  update public.accounts set name = 'Stale', updated_at = 1500 where id = acc;
  select name, updated_at into r from public.accounts where id = acc;
  if r.name <> 'Renamed' or r.updated_at <> 2000 then
    raise exception 'accounts: stale update changed the row (%)', row_to_json(r);
  end if;
end
$$;

-- Without a user in the JWT, delete_my_account refuses.
select set_config('request.jwt.claims', '{"role":"authenticated"}', true);
do $$
begin
  begin
    perform public.delete_my_account();
  exception when insufficient_privilege then
    return;  -- 42501 from the null-uid guard; anything else propagates
  end;
  raise exception 'delete_my_account: ran without auth.uid()';
end
$$;

select set_config('request.jwt.claims',
  '{"sub":"a0000000-0000-4000-8000-0000000000aa","role":"authenticated"}', true);
select public.delete_my_account();

-- Back to the connector role to inspect every row, then verify.
reset role;

do $$
declare
  t text;
  n bigint;
begin
  foreach t in array array[
    'user_settings', 'accounts', 'categories', 'counterparties', 'income_sources', 'tags',
    'recurring_rules', 'transactions', 'transaction_tags', 'exchange_rates', 'loans',
    'loan_installments', 'loan_payments', 'loan_rate_changes', 'loan_insurances', 'loan_guarantees',
    'savings_profiles', 'savings_rates', 'savings_goals', 'goal_contributions', 'couriers',
    'online_purchases', 'card_statement_notes'
  ] loop
    execute format('select count(*) from public.%I where user_id = $1', t)
      into n using 'a0000000-0000-4000-8000-0000000000aa'::uuid;
    if n <> 0 then
      raise exception '%: delete_my_account left % rows of A', t, n;
    end if;
    execute format('select count(*) from public.%I where user_id = $1', t)
      into n using 'b0000000-0000-4000-8000-0000000000bb'::uuid;
    if n = 0 then
      raise exception '%: delete_my_account removed rows of B', t;
    end if;
  end loop;
  if exists (select 1 from auth.users where id = 'a0000000-0000-4000-8000-0000000000aa') then
    raise exception 'auth.users: delete_my_account left user A';
  end if;
  if not exists (select 1 from auth.users where id = 'b0000000-0000-4000-8000-0000000000bb') then
    raise exception 'auth.users: delete_my_account removed user B';
  end if;
  select count(*) into n from public.transactions
   where user_id = 'b0000000-0000-4000-8000-0000000000bb';
  if n <> 2 then
    raise exception 'transactions: B has % rows, expected 2', n;
  end if;
end
$$;

select 'ISOLATION OK' as result;

rollback;
