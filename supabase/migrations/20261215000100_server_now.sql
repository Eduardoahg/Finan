-- Server clock for the sync engine (spec §5.4): the client compares its own
-- clock against this value to detect skew before trusting `updated_at` ordering.

create function public.server_now()
returns bigint
language sql
stable
security invoker
set search_path = ''
as $$ select (extract(epoch from now()) * 1000)::bigint $$;

revoke all on function public.server_now() from public, anon;
grant execute on function public.server_now() to authenticated;
