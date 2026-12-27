-- Checks for 20261227000200_server_limits and 20261227000300_bug_report_daily_cap.
-- Run as one execute_sql call; it rolls back, so nothing stays.
-- Success returns [{"result":"LIMITS OK"}].
begin;

insert into auth.users (instance_id, id, aud, role, email, created_at, updated_at)
values
  ('00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-0000000000aa',
   'authenticated', 'authenticated', 'limits-a@example.invalid', now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'b0000000-0000-4000-8000-0000000000bb',
   'authenticated', 'authenticated', 'limits-b@example.invalid', now(), now());

do $$
declare
  a constant uuid := 'a0000000-0000-4000-8000-0000000000aa';
  b constant uuid := 'b0000000-0000-4000-8000-0000000000bb';
  ok boolean;
begin
  -- Every synced table but user_settings has its limit.
  if (select count(*) from pg_catalog.pg_trigger
      where tgfoid = 'public.limit_rows_per_user()'::regprocedure) <> 22 then
    raise exception 'a table has no row limit';
  end if;

  set local role authenticated;
  perform set_config('request.jwt.claims',
    json_build_object('sub', a, 'role', 'authenticated')::text, true);

  -- Exactly at the limit is fine; one more is refused with class 23.
  insert into public.tags (id, user_id, created_at, updated_at, name)
  select ('a0000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid, a, 1000, 1000, 'T' || n
  from generate_series(1, 5000) n;
  ok := false;
  begin
    insert into public.tags (id, user_id, created_at, updated_at, name)
    values ('a0000000-0000-4000-8000-000000009999', a, 1000, 1000, 'One more');
  exception when check_violation then ok := sqlerrm = 'row_limit_reached';
  end;
  if not ok then raise exception 'row limit not enforced'; end if;

  -- A full account can still change what it has, through the app's upsert.
  insert into public.tags (id, user_id, created_at, updated_at, name)
  values ('a0000000-0000-4000-8000-000000000001', a, 1000, 2000, 'Renamed')
  on conflict (id) do update set name = excluded.name, updated_at = excluded.updated_at;
  if (select name from public.tags
      where id = 'a0000000-0000-4000-8000-000000000001') <> 'Renamed' then
    raise exception 'a full account cannot update';
  end if;

  -- Another account is not affected.
  perform set_config('request.jwt.claims',
    json_build_object('sub', b, 'role', 'authenticated')::text, true);
  insert into public.tags (id, user_id, created_at, updated_at, name)
  values ('b0000000-0000-4000-8000-000000000001', b, 1000, 1000, 'Mine');

  -- Text without a maximum before.
  ok := false;
  begin
    insert into public.tags (id, user_id, created_at, updated_at, name, color_token)
    values ('b0000000-0000-4000-8000-000000000002', b, 1000, 1000, 'tag', repeat('x', 65));
  exception when check_violation then ok := true;
  end;
  if not ok then raise exception 'long text accepted'; end if;
  reset role;

  -- Old reports go away with the next one, and never block it, however many.
  insert into public.bug_reports (created_at, kind, message, app_version, platform)
  values (now() - interval '46 days', 'other', 'limits test old report', '0.4.0', 'web');
  insert into public.bug_reports (created_at, kind, message, app_version, platform)
  select now() - interval '2 days', 'other', 'limits test filler', '0.4.0', 'web'
  from generate_series(1, 5000);
  perform public.submit_bug_report('bug', 'limits test new report', '0.4.0', 'android');
  if exists (select 1 from public.bug_reports where message = 'limits test old report') then
    raise exception 'old report kept';
  end if;
  if (select count(*) from public.bug_reports where message = 'limits test filler') <> 5000 then
    raise exception 'recent report deleted';
  end if;

  -- 100 in 24 hours, real ones included: the 100th is accepted and the next one
  -- is refused, with the hourly cap far away.
  insert into public.bug_reports (created_at, kind, message, app_version, platform)
  select now() - interval '3 hours', 'other', 'limits test today', '0.4.0', 'web'
  from generate_series(1, 99 - (
    select count(*) from public.bug_reports where created_at > now() - interval '24 hours'
  ));
  perform public.submit_bug_report('bug', 'limits test number 100', '0.4.0', 'android');
  ok := false;
  begin
    perform public.submit_bug_report('bug', 'limits test one more', '0.4.0', 'android');
  exception when raise_exception then ok := sqlerrm = 'bug_report_rate_limited';
  end;
  if not ok then raise exception 'daily cap not enforced'; end if;
end;
$$;

select 'LIMITS OK' as result;

rollback;
