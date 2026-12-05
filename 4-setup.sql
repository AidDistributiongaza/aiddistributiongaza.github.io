-- Aid distribution: tables + row-level security. Run once in the SQL Editor of YOUR OWN Supabase project.
create table if not exists public.people (
  id bigint generated always as identity primary key,
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  nid text not null default '',
  phone text not null default '',
  region text not null default '',
  area text not null default '',
  addr text not null default '',
  family int not null default 1,
  merged boolean not null default false,
  created_at timestamptz not null default now()
);
create table if not exists public.receipts (
  person_id bigint primary key references public.people(id) on delete cascade,
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  received_at timestamptz not null default now(),
  by text not null default ''
);
create table if not exists public.activity_log (
  id bigint generated always as identity primary key,
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  person_id bigint,
  kind text not null,
  by text not null default '',
  at timestamptz not null default now()
);
create table if not exists public.dup_dismissed (
  owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  primary key (owner, name)
);
create unique index if not exists people_owner_nid_uq on public.people (owner, nid) where nid <> '' and not merged;
create index if not exists people_owner_idx on public.people (owner);
create index if not exists receipts_owner_idx on public.receipts (owner);
create index if not exists log_owner_idx on public.activity_log (owner, at desc);

alter table public.people enable row level security;
alter table public.receipts enable row level security;
alter table public.activity_log enable row level security;
alter table public.dup_dismissed enable row level security;

do $$ declare t text; begin
  foreach t in array array['people','receipts','activity_log','dup_dismissed'] loop
    execute format('drop policy if exists own_rows on public.%I', t);
    execute format('create policy own_rows on public.%I for all to authenticated using (owner = (select auth.uid())) with check (owner = (select auth.uid()))', t);
    execute format('revoke all on public.%I from anon', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
  end loop;
end $$;
