-- Checks for 20261222000100_bug_reports. Run as one execute_sql call; it rolls
-- back, so nothing stays. Success returns [{"result":"BUG REPORTS OK"}].
begin;

do $$
declare
  before_count bigint;
  ok boolean;
begin
  select count(*) into before_count from public.bug_reports;

  -- The publishable key (anon) can submit through the function.
  set local role anon;
  perform public.submit_bug_report('bug', '  La app se cierra al abrir  ', '0.4.0', 'android');
  reset role;
  if (select count(*) from public.bug_reports) <> before_count + 1 then
    raise exception 'anon submit did not insert';
  end if;
  if not exists (
    select 1 from public.bug_reports
    where message = 'La app se cierra al abrir' and kind = 'bug' and platform = 'android'
  ) then
    raise exception 'message not stored trimmed';
  end if;

  -- anon and authenticated cannot read, insert, update or delete directly.
  set local role anon;
  begin
    perform 1 from public.bug_reports limit 1;
    raise exception 'anon can read';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.bug_reports (kind, message, app_version, platform)
    values ('bug', 'directo sin funcion', '0.4.0', 'web');
    raise exception 'anon can insert';
  exception when insufficient_privilege then null;
  end;
  reset role;

  set local role authenticated;
  begin
    perform 1 from public.bug_reports limit 1;
    raise exception 'authenticated can read';
  exception when insufficient_privilege then null;
  end;
  begin
    delete from public.bug_reports;
    raise exception 'authenticated can delete';
  exception when insufficient_privilege then null;
  end;
  reset role;

  -- Bad input is rejected by the checks.
  ok := false;
  begin
    perform public.submit_bug_report('bug', 'corto', '0.4.0', 'android');
  exception when check_violation then ok := true;
  end;
  if not ok then raise exception 'short message accepted'; end if;

  ok := false;
  begin
    perform public.submit_bug_report('spam', 'mensaje suficientemente largo', '0.4.0', 'android');
  exception when check_violation then ok := true;
  end;
  if not ok then raise exception 'unknown kind accepted'; end if;

  ok := false;
  begin
    perform public.submit_bug_report('bug', 'mensaje suficientemente largo', 'x', 'android');
  exception when check_violation then ok := true;
  end;
  if not ok then raise exception 'bad version accepted'; end if;

  -- The hourly cap stops the 61st report.
  insert into public.bug_reports (kind, message, app_version, platform)
  select 'other', 'relleno para el tope', '0.4.0', 'web'
  from generate_series(1, greatest(0, 60 - (
    select count(*) from public.bug_reports where created_at > now() - interval '1 hour'
  )));
  ok := false;
  begin
    perform public.submit_bug_report('bug', 'mensaje suficientemente largo', '0.4.0', 'android');
  exception when raise_exception then
    ok := sqlerrm = 'bug_report_rate_limited';
  end;
  if not ok then raise exception 'hourly cap not enforced'; end if;
end;
$$;

select 'BUG REPORTS OK' as result;

rollback;
