-- PassGuard core schema v1. The game works without this database; it only holds optional copies.
create schema if not exists private;
revoke all on schema private from public;

create table public.game_saves (
  user_id        uuid        not null default auth.uid() references auth.users (id) on delete cascade,
  slot           smallint    not null default 1 check (slot between 1 and 3),
  schema_version integer     not null check (schema_version >= 1),
  rev            bigint      not null check (rev >= 1),
  body           text        not null check (octet_length(body) between 2 and 65536),
  sum            text        not null check (sum ~ '^[0-9a-f]{64}$'),
  build          text        not null check (char_length(build) between 1 and 40),
  updated_at     timestamptz not null default now(),
  primary key (user_id, slot)
);

create table public.battle_records (
  id         uuid        primary key,
  user_id    uuid        not null default auth.uid() references auth.users (id) on delete cascade,
  mode       text        not null check (mode in ('element', 'legion')),
  level_id   text        not null check (level_id ~ '^[A-Z][0-9]{2}$'),
  seed       bigint      not null,
  build      text        not null check (char_length(build) between 1 and 40),
  won        boolean     not null,
  kills      integer     not null check (kills between 0 and 100000),
  ticks      integer     not null check (ticks between 1 and 1000000),
  created_at timestamptz not null default now()
);
create index battle_records_user_time on public.battle_records (user_id, created_at desc);

create table public.app_versions (
  build           text        primary key check (char_length(build) between 1 and 40),
  save_schema     integer     not null check (save_schema >= 1),
  min_save_schema integer     not null check (min_save_schema between 1 and save_schema),
  released_at     timestamptz not null default now()
);

-- A save moves forward one revision at a time, never to an older format, and must match its checksum.
create function private.guard_save() returns trigger language plpgsql set search_path = '' as $$
begin
  if new.sum <> encode(sha256(convert_to(new.body, 'UTF8')), 'hex') then raise exception 'save checksum mismatch' using errcode = '22000'; end if;
  if tg_op = 'UPDATE' then
    if new.user_id <> old.user_id or new.slot <> old.slot then raise exception 'save owner is fixed' using errcode = '42501'; end if;
    if new.rev <> old.rev + 1 then raise exception 'save revision conflict' using errcode = '40001'; end if;
    if new.schema_version < old.schema_version then raise exception 'older save format refused' using errcode = '22000'; end if;
  elsif new.rev <> 1 then raise exception 'first revision must be 1' using errcode = '22000';
  end if;
  new.updated_at := now();
  return new;
end $$;
revoke all on function private.guard_save() from public;
create trigger guard_save before insert or update on public.game_saves for each row execute function private.guard_save();

alter table public.game_saves     enable row level security;
alter table public.battle_records enable row level security;
alter table public.app_versions   enable row level security;

revoke all on public.game_saves, public.battle_records, public.app_versions from anon, authenticated;
grant select, insert, delete on public.game_saves to authenticated;
grant update (schema_version, rev, body, sum, build) on public.game_saves to authenticated;
grant select, insert, delete on public.battle_records to authenticated;
grant select on public.app_versions to anon, authenticated;

create policy saves_select on public.game_saves for select to authenticated using ((select auth.uid()) = user_id);
create policy saves_insert on public.game_saves for insert to authenticated with check ((select auth.uid()) = user_id);
create policy saves_update on public.game_saves for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy saves_delete on public.game_saves for delete to authenticated using ((select auth.uid()) = user_id);
create policy records_select on public.battle_records for select to authenticated using ((select auth.uid()) = user_id);
create policy records_insert on public.battle_records for insert to authenticated with check ((select auth.uid()) = user_id);
create policy records_delete on public.battle_records for delete to authenticated using ((select auth.uid()) = user_id);
create policy versions_read on public.app_versions for select to anon, authenticated using (true);
