-- Optional time of the due-date notice of a recurring rule: minutes since
-- local midnight, null = default time. It never changes when the movement is
-- posted. Clients without the column keep syncing: they do not send it, so
-- an upsert of theirs leaves the stored value as it is.
--
-- Apply before publishing a client that sends the column.

alter table public.recurring_rules
  add column notice_minute bigint
    constraint recurring_rules_notice_minute_check
    check (notice_minute is null or notice_minute between 0 and 1439);
