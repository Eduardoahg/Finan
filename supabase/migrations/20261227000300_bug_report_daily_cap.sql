-- Problem reports: at most 100 in any 24 hours, kept for 45 days. That bounds
-- the table (45 x 100 = 4500 rows), so the fixed total of 5000 goes away: new
-- reports are never refused because of old ones, only for up to a day.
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
  delete from public.bug_reports where created_at < now() - interval '45 days';
  if (
    select count(*) from public.bug_reports
    where created_at > now() - interval '1 hour'
  ) >= 60 or (
    select count(*) from public.bug_reports
    where created_at > now() - interval '24 hours'
  ) >= 100 then
    raise exception 'bug_report_rate_limited' using errcode = 'P0001';
  end if;
  insert into public.bug_reports (kind, message, app_version, platform)
  values (p_kind, btrim(p_message), p_app_version, p_platform);
end;
$$;
