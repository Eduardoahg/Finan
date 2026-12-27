-- Look of the app chosen by the user (accent color and home cards), as the
-- JSON text the client writes; null = never chosen. The client validates it
-- when reading, so only its size is checked here. Clients without the column
-- keep syncing: they do not send it, so an upsert of theirs leaves the stored
-- value as it is.
--
-- Apply before publishing a client that sends the column.

alter table public.user_settings
  add column appearance text
    constraint user_settings_appearance_length
    check (char_length(appearance) <= 2000);
