revoke all on table public.wishlist_items from anon;
revoke all on table public.wishlist_items from public;
grant select, insert, update, delete on table public.wishlist_items to authenticated;
