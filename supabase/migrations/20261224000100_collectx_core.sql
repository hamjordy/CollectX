-- CollectX initial Supabase schema
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.collections (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 80),
  game text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.collection_cards (
  id uuid primary key default gen_random_uuid(),
  collection_id uuid not null references public.collections(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  provider text,
  provider_card_id text,
  game text not null,
  name text not null,
  set_name text,
  card_number text,
  language text,
  variant text,
  image_url text,
  quantity integer not null default 1 check (quantity between 1 and 9999),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists collections_user_id_idx on public.collections(user_id);
create index if not exists collection_cards_collection_id_idx on public.collection_cards(collection_id);
create index if not exists collection_cards_user_id_idx on public.collection_cards(user_id);
create index if not exists collection_cards_provider_id_idx on public.collection_cards(provider, provider_card_id);

alter table public.profiles enable row level security;
alter table public.collections enable row level security;
alter table public.collection_cards enable row level security;

drop policy if exists "Users read own profile" on public.profiles;
create policy "Users read own profile" on public.profiles for select to authenticated using (auth.uid() = id);
drop policy if exists "Users create own profile" on public.profiles;
create policy "Users create own profile" on public.profiles for insert to authenticated with check (auth.uid() = id);
drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile" on public.profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "Users manage own collections" on public.collections;
create policy "Users manage own collections" on public.collections for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "Users manage own cards" on public.collection_cards;
create policy "Users manage own cards" on public.collection_cards for all to authenticated using (auth.uid() = user_id) with check (
  auth.uid() = user_id and exists (
    select 1 from public.collections c where c.id = collection_id and c.user_id = auth.uid()
  )
);

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at before update on public.profiles
for each row execute function public.set_updated_at();

drop trigger if exists collections_set_updated_at on public.collections;
create trigger collections_set_updated_at before update on public.collections
for each row execute function public.set_updated_at();

drop trigger if exists collection_cards_set_updated_at on public.collection_cards;
create trigger collection_cards_set_updated_at before update on public.collection_cards
for each row execute function public.set_updated_at();
