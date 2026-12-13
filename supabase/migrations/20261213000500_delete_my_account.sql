-- Account deletion RPC: removes every row of the calling user from the 23
-- syncable tables, then the auth user itself.
--
-- SECURITY DEFINER because authenticated has no DELETE privilege on the
-- tables (clients never hard-delete). search_path is empty, so every name is
-- schema-qualified, and every delete is filtered by the caller's own id.
--
-- Row FKs are ON DELETE RESTRICT, so the tables are emptied children first
-- (reverse dependency order). categories.parent_id points to its own table;
-- one statement removes both levels.
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception using
      errcode = '42501',
      message = 'delete_my_account needs an authenticated user';
  end if;

  delete from public.transaction_tags where user_id = uid;
  delete from public.goal_contributions where user_id = uid;
  delete from public.loan_payments where user_id = uid;
  delete from public.loan_installments where user_id = uid;
  delete from public.loan_rate_changes where user_id = uid;
  delete from public.loan_insurances where user_id = uid;
  delete from public.loan_guarantees where user_id = uid;
  delete from public.card_statement_notes where user_id = uid;
  delete from public.savings_rates where user_id = uid;
  delete from public.savings_profiles where user_id = uid;
  delete from public.savings_goals where user_id = uid;
  delete from public.transactions where user_id = uid;
  delete from public.online_purchases where user_id = uid;
  delete from public.couriers where user_id = uid;
  delete from public.loans where user_id = uid;
  delete from public.recurring_rules where user_id = uid;
  delete from public.income_sources where user_id = uid;
  delete from public.tags where user_id = uid;
  delete from public.categories where user_id = uid;
  delete from public.counterparties where user_id = uid;
  delete from public.exchange_rates where user_id = uid;
  delete from public.accounts where user_id = uid;
  delete from public.user_settings where user_id = uid;

  delete from auth.users where id = uid;
end
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
