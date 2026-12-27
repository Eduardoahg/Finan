# Supabase SQL tests

There is no Supabase CLI, Docker or `psql` on the dev machine. These tests run
against the real project (`qzwlixitfherrdesthan`) through the Supabase MCP
connector tool `execute_sql`.

## isolation_test.sql

Two-user isolation test for the 23 syncable tables and `delete_my_account()`.

### How to run

1. Send the whole content of `isolation_test.sql` as one `execute_sql` call.
   The connector accepts explicit `begin;` ... `rollback;`, so the script runs
   in one transaction and nothing stays in the database.
2. The connector returns only the result of the last statement that returns
   rows. On success that is:

   ```
   [{"result":"ISOLATION OK"}]
   ```

   On failure the call returns an error with the failing check, in the form
   `<table>: <case>`, for example `ERROR: P0001: accounts: B sees 1 rows of A`.
   The error aborts the transaction, so nothing stays either.
3. Check that nothing was left (run it before and after; both must match, and
   on this project both are 0 today):

   ```sql
   select (select count(*) from auth.users) as auth_users,
          (select sum((xpath('/row/c/text()', query_to_xml(
             format('select count(*) as c from public.%I', table_name),
             false, true, '')))[1]::text::bigint)
             from information_schema.tables
            where table_schema = 'public' and table_type = 'BASE TABLE') as public_rows;
   ```

### What it checks

Fixture: users A and B in `auth.users`, each with at least one row in every
syncable table, linked to each other through every kind of FK (subcategory,
income source defaults, rule, loan, courier, online purchase, transactions,
tags, installments, payments, rate changes, insurances, guarantees, savings
profile and rate, goal and contribution, card statement note).

Users are simulated with `set local role authenticated` (or `anon`) and
`set_config('request.jwt.claims', '{"sub":"<uuid>","role":"authenticated"}', true)`.

Setup checks (connector role):
- Exactly 23 public base tables have a `user_id` column (the test's table list).
- `anon` and `public` lack EXECUTE on `delete_my_account()`; `authenticated`
  has it (`has_function_privilege`). Calling it as anon would raise 42501 from
  the null-uid guard anyway, so the ACL is the real check.

For each of the 23 tables, as B:
- B sees 0 rows of A (and sees its own rows, so the check is not vacuous).
- B cannot insert a copy of A's row with A's `user_id` (RLS 42501, or 23503
  from `assert_same_owner` when it fires first).
- B's `update` of A's row affects 0 rows; the same update on B's own row
  affects exactly 1 row (positive control).
- `delete` raises 42501: `authenticated` has no DELETE privilege.

For each of the 23 tables, as `anon`: reading returns 0 rows (today it raises
42501 because `anon` has no privileges; both count as 0 rows).

Single cases:
- B cannot insert its own transaction with A's `account_id` (23503,
  `assert_same_owner`).
- B inserting a `tags` row (no FKs, no owner trigger) with A's `user_id` fails
  with exactly 42501: the RLS INSERT WITH CHECK itself. In FK tables
  `assert_same_owner` judges links against `new.user_id` and fires first (23503).
- The anon call attempt on `delete_my_account()` raises 42501.
- An `update` that changes `user_id`, `id` and `created_at` keeps them as they
  were (`sync_guard`).
- An `update` with an older `updated_at` does not change the row (`sync_guard`).
- `delete_my_account()` without a `sub` in the JWT raises exactly 42501.
- `delete_my_account()` as A removes every row of A in the 23 tables and A in
  `auth.users`, and leaves every row of B and B itself.

## limits_test.sql

Limits of `20261227000200_server_limits` and `20261227000300_bug_report_daily_cap`
(apply both first). Run it the same way; success returns
`[{"result":"LIMITS OK"}]`. It checks that the 22 tables have a row limit, that a
full account can still update its rows, that another account is not affected,
that long text is refused, that problem reports older than 45 days are deleted,
and that no more than 100 are accepted in 24 hours.
