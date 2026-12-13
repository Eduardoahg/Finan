-- public.rls_auto_enable() came with the project: it is the SECURITY DEFINER
-- function behind the event trigger `ensure_rls` (ddl_command_end on
-- CREATE TABLE / CREATE TABLE AS / SELECT INTO), which turns on RLS for new
-- tables in public. It returns event_trigger, so no client can call it with a
-- result, but it is still listed as executable by anon and authenticated.
-- Event triggers do not check EXECUTE, so revoking it keeps the trigger
-- working and clears the security advisor warnings.
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
