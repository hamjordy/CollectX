create table if not exists public.wishlist_items (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null,
  name text not null,
  game text not null,
  set_name text not null default '',
  card_number text not null default '',
  target_price numeric(12,2) not null default 0 check (target_price >= 0),
  priority text not null default 'Normal' check (priority in ('High', 'Normal', 'Low')),
  notes text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, id)
);

alter table public.wishlist_items enable row level security;

create policy "Users manage own wishlist items"
on public.wishlist_items
for all
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

grant select, insert, update, delete on public.wishlist_items to authenticated;
