-- Limits so one account (or a leaked publishable key) cannot fill the
-- database: length of the text columns that had none, rows per account, and
-- how many problem reports are kept.
--
-- They are far above normal use. A refused row raises class 23, which the app
-- marks as rejected and shows to the user, instead of retrying it for ever.

-- 1. Text columns without a maximum.
alter table public.user_settings
  add constraint user_settings_secondary_currencies_length check (char_length(secondary_currencies) <= 2000),
  add constraint user_settings_locale_length check (char_length(locale) <= 35);
alter table public.accounts
  add constraint accounts_color_token_length check (char_length(color_token) <= 64),
  add constraint accounts_icon_length check (char_length(icon) <= 64);
alter table public.categories
  add constraint categories_color_token_length check (char_length(color_token) <= 64),
  add constraint categories_icon_length check (char_length(icon) <= 64);
alter table public.tags
  add constraint tags_color_token_length check (char_length(color_token) <= 64);
alter table public.transactions
  add constraint transactions_receipt_ref_length check (char_length(receipt_ref) <= 300),
  add constraint transactions_external_ref_length check (char_length(external_ref) <= 500);
alter table public.savings_goals
  add constraint savings_goals_color_token_length check (char_length(color_token) <= 64),
  add constraint savings_goals_icon_length check (char_length(icon) <= 64);

-- 2. Rows per account, deleted ones included (they stay as tombstones).
-- Once per statement, over the rows it really inserted: an upsert that only
-- updates counts nothing. Two calls at the same time may go slightly over.
create function public.limit_rows_per_user()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  max_rows constant bigint := tg_argv[0]::bigint;
  owner_id uuid;
  total bigint;
begin
  for owner_id in select distinct r.user_id from new_rows r loop
    execute format('select count(*) from public.%I where user_id = $1', tg_table_name)
      into total using owner_id;
    if total > max_rows then
      raise exception 'row_limit_reached' using errcode = '23514', table = tg_table_name;
    end if;
  end loop;
  return null;
end;
$$;

revoke all on function public.limit_rows_per_user() from public, anon, authenticated;

-- user_settings is not here: it already has one row per account.
do $$
declare
  t record;
begin
  for t in
    select * from (values
      ('accounts', 2000),
      ('categories', 5000),
      ('counterparties', 10000),
      ('income_sources', 2000),
      ('tags', 5000),
      ('recurring_rules', 5000),
      ('transactions', 100000),
      ('transaction_tags', 200000),
      ('exchange_rates', 50000),
      ('loans', 5000),
      ('loan_installments', 50000),
      ('loan_payments', 20000),
      ('loan_rate_changes', 10000),
      ('loan_insurances', 5000),
      ('loan_guarantees', 5000),
      ('savings_profiles', 2000),
      ('savings_rates', 10000),
      ('savings_goals', 5000),
      ('goal_contributions', 20000),
      ('couriers', 2000),
      ('online_purchases', 20000),
      ('card_statement_notes', 10000)
    ) as limits (table_name, max_rows)
  loop
    execute format(
      'create trigger trg_%s_limit after insert on public.%I '
      'referencing new table as new_rows for each statement '
      'execute function public.limit_rows_per_user(%L)',
      t.table_name, t.table_name, t.max_rows
    );
  end loop;
end;
$$;

-- 3. Problem reports: one year, and never more than 5000. When it is full,
-- new ones are refused, so a flood cannot push out the real ones.
create or replace function public.submit_bug_report(
  p_kind text,
  p_message text,
  p_app_version text,
  p_platform text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Serialize submissions so concurrent calls cannot both pass the caps.
  perform pg_advisory_xact_lock(hashtext('public.submit_bug_report'));
  delete from public.bug_reports where created_at < now() - interval '1 year';
  if (
    select count(*) from public.bug_reports
    where created_at > now() - interval '1 hour'
  ) >= 60 or (select count(*) from public.bug_reports) >= 5000 then
    raise exception 'bug_report_rate_limited' using errcode = 'P0001';
  end if;
  insert into public.bug_reports (kind, message, app_version, platform)
  values (p_kind, btrim(p_message), p_app_version, p_platform);
end;
$$;
