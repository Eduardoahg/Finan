-- Anonymous problem reports sent from the app (spec 2026-12-22-bug-report-design).
--
-- No user id, email, device id or IP is stored: only what the person typed,
-- the kind, the app version and the platform. Clients cannot read, change or
-- delete rows: RLS is on and there are no policies. The only way in is
-- submit_bug_report(), which validates and applies a global hourly cap so a
-- leaked publishable key cannot flood the table.

create table public.bug_reports (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  kind text not null check (kind in ('bug', 'idea', 'other')),
  message text not null check (char_length(message) between 10 and 2000 and message = btrim(message)),
  app_version text not null check (app_version ~ '^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$'),
  platform text not null check (platform in ('android', 'windows', 'web'))
);

create index bug_reports_created_at_idx on public.bug_reports (created_at);

alter table public.bug_reports enable row level security;
revoke all on public.bug_reports from public, anon, authenticated;

create function public.submit_bug_report(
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
  -- Serialize submissions so concurrent calls cannot both pass the cap.
  perform pg_advisory_xact_lock(hashtext('public.submit_bug_report'));
  if (
    select count(*) from public.bug_reports
    where created_at > now() - interval '1 hour'
  ) >= 60 then
    raise exception 'bug_report_rate_limited' using errcode = 'P0001';
  end if;
  insert into public.bug_reports (kind, message, app_version, platform)
  values (p_kind, btrim(p_message), p_app_version, p_platform);
end;
$$;

revoke all on function public.submit_bug_report(text, text, text, text) from public;
grant execute on function public.submit_bug_report(text, text, text, text) to anon, authenticated;
