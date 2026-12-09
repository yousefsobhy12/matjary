-- Matjary S4 (2/4): row level security + explicit grants.
--
-- Automatic API grants for new tables are DISABLED on this project, so
-- nothing is reachable through the Data API until granted here. Automatic
-- RLS is enabled, but RLS is still switched on explicitly per table so the
-- migrations stay correct on any project configuration.
--
-- Model:
--   * Catalog (categories/products/images/variants/shipping rates):
--     public read of active rows only. Writes are service_role / dashboard
--     only (no client write policies at all).
--   * Per-user data (profiles/addresses/wishlist/cart): own rows only.
--   * Orders and children: owner can read; all writes go through the
--     place_order / cancel_order RPCs (migration 3). No client INSERT/
--     UPDATE/DELETE grants, so totals/stock can never be forged.
--   * promo_codes: completely closed to clients. Validated only inside
--     security-definer RPCs, so codes/limits cannot be enumerated.
-- service_role bypasses RLS by design (Supabase platform behavior); that key
-- must never ship in the app or the repo.

grant usage on schema public to anon, authenticated;

-- Start from zero: no table privileges for anyone via the API roles.
revoke all on table
  public.categories,
  public.products,
  public.product_images,
  public.product_variants,
  public.profiles,
  public.shipping_rates,
  public.addresses,
  public.wishlist_items,
  public.cart_items,
  public.promo_codes,
  public.orders,
  public.order_items,
  public.payments,
  public.delivery_tracking
from public, anon, authenticated;

-- Enable RLS on every table.
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.product_images enable row level security;
alter table public.product_variants enable row level security;
alter table public.profiles enable row level security;
alter table public.shipping_rates enable row level security;
alter table public.addresses enable row level security;
alter table public.wishlist_items enable row level security;
alter table public.cart_items enable row level security;
alter table public.promo_codes enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.payments enable row level security;
alter table public.delivery_tracking enable row level security;

-- ---------------------------------------------------------------------------
-- Public catalog read (active rows only)
-- ---------------------------------------------------------------------------

grant select on table public.categories to anon, authenticated;
drop policy if exists categories_public_read on public.categories;
create policy categories_public_read
  on public.categories
  for select
  to anon, authenticated
  using (is_active);

grant select on table public.products to anon, authenticated;
drop policy if exists products_public_read on public.products;
create policy products_public_read
  on public.products
  for select
  to anon, authenticated
  using (is_active);

grant select on table public.product_images to anon, authenticated;
drop policy if exists product_images_public_read on public.product_images;
create policy product_images_public_read
  on public.product_images
  for select
  to anon, authenticated
  using (
    exists (
      select 1
      from public.products p
      where p.id = product_images.product_id
        and p.is_active
    )
  );

grant select on table public.product_variants to anon, authenticated;
drop policy if exists product_variants_public_read on public.product_variants;
create policy product_variants_public_read
  on public.product_variants
  for select
  to anon, authenticated
  using (
    is_active
    and exists (
      select 1
      from public.products p
      where p.id = product_variants.product_id
        and p.is_active
    )
  );

grant select on table public.shipping_rates to anon, authenticated;
drop policy if exists shipping_rates_public_read on public.shipping_rates;
create policy shipping_rates_public_read
  on public.shipping_rates
  for select
  to anon, authenticated
  using (is_active);

-- ---------------------------------------------------------------------------
-- Profiles: own row only (insert is a fallback; the auth trigger normally
-- creates the row -- see migration 1)
-- ---------------------------------------------------------------------------

grant select, insert, update on table public.profiles to authenticated;

drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own
  on public.profiles
  for select
  to authenticated
  using (id = auth.uid());

drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own
  on public.profiles
  for insert
  to authenticated
  with check (id = auth.uid());

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own
  on public.profiles
  for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- ---------------------------------------------------------------------------
-- Per-user data: full CRUD on own rows only
-- ---------------------------------------------------------------------------

grant select, insert, update, delete on table public.addresses to authenticated;
drop policy if exists addresses_own_rows on public.addresses;
create policy addresses_own_rows
  on public.addresses
  for all
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

grant select, insert, update, delete on table public.wishlist_items to authenticated;
drop policy if exists wishlist_items_own_rows on public.wishlist_items;
create policy wishlist_items_own_rows
  on public.wishlist_items
  for all
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

grant select, insert, update, delete on table public.cart_items to authenticated;
drop policy if exists cart_items_own_rows on public.cart_items;
create policy cart_items_own_rows
  on public.cart_items
  for all
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- Orders and children: owner read-only. Writes only via RPCs (migration 3),
-- which run as security definer and re-check ownership themselves.
-- ---------------------------------------------------------------------------

grant select on table public.orders to authenticated;
drop policy if exists orders_select_own on public.orders;
create policy orders_select_own
  on public.orders
  for select
  to authenticated
  using (user_id = auth.uid());

grant select on table public.order_items to authenticated;
drop policy if exists order_items_select_own on public.order_items;
create policy order_items_select_own
  on public.order_items
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.orders o
      where o.id = order_items.order_id
        and o.user_id = auth.uid()
    )
  );

grant select on table public.payments to authenticated;
drop policy if exists payments_select_own on public.payments;
create policy payments_select_own
  on public.payments
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.orders o
      where o.id = payments.order_id
        and o.user_id = auth.uid()
    )
  );

grant select on table public.delivery_tracking to authenticated;
drop policy if exists delivery_tracking_select_own on public.delivery_tracking;
create policy delivery_tracking_select_own
  on public.delivery_tracking
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.orders o
      where o.id = delivery_tracking.order_id
        and o.user_id = auth.uid()
    )
  );

-- ---------------------------------------------------------------------------
-- promo_codes: intentionally NO grants and NO policies for anon /
-- authenticated (already revoked above). Only security-definer RPCs and
-- service_role can read it.
-- ---------------------------------------------------------------------------
