-- Only product tables change. Historical synthetic subject fixtures predate
-- Auth accounts, so enforce on new rows without rewriting legacy records.
alter table public.history add constraint history_auth_owner
  foreign key (owner) references auth.users(id) on delete cascade not valid;
alter table public.short_totals add constraint totals_auth_owner
  foreign key (owner) references auth.users(id) on delete cascade not valid;
