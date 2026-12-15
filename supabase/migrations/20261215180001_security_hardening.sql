-- Matjary S16: security hardening pass.
--
-- The S4 model already holds (verified live 2026-12-15, see
-- supabase/tests/verify_s16.sql): RLS on all 14 tables,
-- owner-only policies for per-user data, public read of the
-- active catalog only, no client writes to prices/stock/
-- payments/promo codes, and every RPC security-definer with a
-- fixed search_path, EXECUTE for authenticated only, and its
-- own auth.uid() + ownership checks. This migration closes
-- the smaller gaps that audit found:
--
--   1. normalize_search_text (S7) kept the default PUBLIC
--      EXECUTE. It is a pure text function and reads no data,
--      but the app never calls it (it searches the generated
--      columns), so nobody needs to execute it directly.
--      Revoking does not affect the generated columns: they
--      still compute on insert/update (verified in a rolled
--      back transaction before applying this).
--   2. The product-images bucket had no size or mime limits.
--      All 145 live objects are WebP under 153 KB; uploads are
--      service-role only (no client write policies), so the
--      limits are a guard rail for the upload path, set
--      generously above the real catalog images.
--   3. Future tables created by postgres in public would
--      inherit TRUNCATE/REFERENCES/TRIGGER/MAINTAIN for anon
--      and authenticated from the project's default
--      privileges. RLS does not apply to TRUNCATE, and no
--      client role needs any of those. New tables must now
--      get every client privilege explicitly, like the
--      existing ones did in the S4 grants migration.
--      service_role defaults are left alone: that key is
--      server-only and bypasses RLS by design.
--   4. Client-writable text/quantity columns had no upper
--      bounds. The app validates its own forms, but RLS lets
--      any signed-in client write its own rows directly, so
--      the database now caps them at generous values that no
--      real store data approaches.

-- 1. Search normalization is not API surface.
revoke all on function public.normalize_search_text(text)
  from public, anon, authenticated;

-- 2. Bucket guard rails (public read stays: catalog images).
update storage.buckets
   set file_size_limit = 2097152,
       allowed_mime_types = array['image/webp', 'image/jpeg', 'image/png']
 where id = 'product-images';

-- 3. No inherited client privileges on future tables.
alter default privileges for role postgres in schema public
  revoke all on tables from anon, authenticated;

-- 4. Input bounds on client-writable columns.
alter table public.cart_items
  add constraint cart_items_quantity_bounded
  check (quantity <= 999);

alter table public.profiles
  add constraint profiles_full_name_bounded
    check (full_name is null or length(full_name) <= 120),
  add constraint profiles_phone_bounded
    check (phone is null or length(phone) <= 20),
  add constraint profiles_avatar_url_bounded
    check (avatar_url is null or length(avatar_url) <= 2048);

alter table public.addresses
  add constraint addresses_label_bounded
    check (label is null or length(label) <= 60),
  add constraint addresses_recipient_name_bounded
    check (length(recipient_name) <= 120),
  add constraint addresses_phone_bounded
    check (length(phone) <= 20),
  add constraint addresses_city_bounded
    check (length(city) <= 120),
  add constraint addresses_street_bounded
    check (length(street) <= 300),
  add constraint addresses_building_bounded
    check (building is null or length(building) <= 60),
  add constraint addresses_floor_bounded
    check (floor is null or length(floor) <= 60),
  add constraint addresses_apartment_bounded
    check (apartment is null or length(apartment) <= 60),
  add constraint addresses_notes_bounded
    check (notes is null or length(notes) <= 500);

-- Order notes arrive through place_order (security definer),
-- so the bound lives on the table it writes.
alter table public.orders
  add constraint orders_notes_bounded
  check (notes is null or length(notes) <= 1000);
