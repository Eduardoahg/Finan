-- Common trigger functions for every syncable table (ARCHITECTURE §5.2, §5.3).

-- Last-write-wins guard: drops updates older than the stored row, keeps
-- id/user_id/created_at immutable and stamps server_updated_at.
create or replace function public.sync_guard()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if new.updated_at < old.updated_at then
      return null;
    end if;
    new.id := old.id;
    new.user_id := old.user_id;
    new.created_at := old.created_at;
  end if;
  new.server_updated_at := now();
  return new;
end
$$;

-- Cross-owner guard: every foreign key of the row must point to a row of the
-- same user. TG_ARGV holds (column, table) pairs fixed when the trigger is
-- created; identifiers are quoted with %I and values are passed with USING,
-- so no user text ever reaches the SQL string.
-- Runs as the invoker: RLS hides other users' rows, and the explicit
-- user_id match also covers roles that bypass RLS.
create or replace function public.assert_same_owner()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
declare
  new_row jsonb := to_jsonb(new);
  old_row jsonb;
  owner_id uuid;
  col text;
  tbl text;
  ref_value text;
  found_row boolean;
  i integer := 0;
begin
  if tg_nargs % 2 <> 0 then
    raise exception 'assert_same_owner needs (column, table) pairs';
  end if;
  if tg_op = 'UPDATE' then
    old_row := to_jsonb(old);
    -- user_id is immutable (sync_guard restores it); judge against the stored owner.
    owner_id := old.user_id;
  else
    owner_id := new.user_id;
  end if;
  while i < tg_nargs loop
    col := tg_argv[i];
    tbl := tg_argv[i + 1];
    ref_value := new_row ->> col;
    if ref_value is not null
       and (old_row is null or ref_value is distinct from old_row ->> col) then
      execute format(
        'select exists (select 1 from public.%I where id = $1 and user_id = $2)',
        tbl
      )
      into found_row
      using ref_value::uuid, owner_id;
      if not found_row then
        raise exception using
          errcode = '23503',
          message = format('%I.%I references a row of another owner', tg_table_name, col);
      end if;
    end if;
    i := i + 2;
  end loop;
  return new;
end
$$;
