-- Matjary S4 (1/4): schema -- enums, tables, indexes, triggers.
--
-- Project settings this relies on / compensates for:
--   * Supabase Free plan, eu-central-1.
--   * Data API enabled, automatic API grants for new tables DISABLED,
--     automatic RLS on new tables ENABLED.
-- Because automatic grants are off, migration 2 grants table privileges
-- explicitly and enables RLS explicitly (belt and braces).
--
-- Money is numeric(12,2) everywhere (EGP). No floats for money.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------

create type public.order_status as enum (
  'pending', 'confirmed', 'preparing', 'shipped', 'delivered', 'cancelled'
);

create type public.payment_method as enum (
  'cash_on_delivery', 'card', 'wallet'
);

create type public.payment_status as enum (
  'pending', 'paid', 'failed', 'refunded', 'cancelled'
);

create type public.discount_type as enum (
  'percent', 'fixed'
);

create type public.delivery_status as enum (
  'pending', 'preparing', 'on_the_way', 'delivered', 'cancelled'
);

-- ---------------------------------------------------------------------------
-- Shared helpers
-- ---------------------------------------------------------------------------

-- Keeps updated_at honest on every UPDATE. Attached per-table below.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Catalog
-- ---------------------------------------------------------------------------

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name_ar text not null,
  name_en text not null,
  image_path text,
  sort_order int not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references public.categories (id) on delete restrict,
  slug text not null unique,
  name_ar text not null,
  name_en text not null,
  description_ar text not null,
  description_en text not null,
  price numeric(12, 2) not null check (price >= 0),
  compare_at_price numeric(12, 2)
    check (compare_at_price is null or compare_at_price > price),
  -- Total availability across all variants. place_order decrements this in
  -- both the variant and non-variant cases (see migration 3), so it must
  -- always be >= the sum of what variant rows promise.
  stock int not null default 0 check (stock >= 0),
  rating numeric(3, 2) not null default 0 check (rating >= 0 and rating <= 5),
  rating_count int not null default 0 check (rating_count >= 0),
  is_featured boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.product_images (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products (id) on delete cascade,
  -- Path inside the public 'product-images' storage bucket, e.g.
  -- 'products/<slug>/1.webp'. Never a full URL: the app builds the URL from
  -- the project URL, so the bucket/project can move without a data rewrite.
  storage_path text not null,
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  unique (product_id, sort_order),
  unique (product_id, storage_path)
);

create table public.product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products (id) on delete cascade,
  sku text not null unique,
  size text,
  color_ar text,
  color_en text,
  -- Added to products.price; may be negative, but place_order rejects a
  -- resulting unit price below zero.
  price_delta numeric(12, 2) not null default 0,
  stock int not null default 0 check (stock >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (size is not null or color_en is not null)
);

-- ---------------------------------------------------------------------------
-- Users
-- ---------------------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text,
  phone text,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Auto-create a profile row for every new auth user. security definer so it
-- can write public.profiles during sign-up (the new user has no session yet
-- in some flows, and RLS would otherwise block the insert).
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, new.raw_user_meta_data ->> 'full_name')
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Shipping + addresses
-- ---------------------------------------------------------------------------

create table public.shipping_rates (
  governorate_code text primary key,
  name_ar text not null,
  name_en text not null,
  fee numeric(12, 2) not null check (fee >= 0),
  min_delivery_days int not null check (min_delivery_days >= 0),
  max_delivery_days int not null check (max_delivery_days >= min_delivery_days),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  label text,
  recipient_name text not null,
  phone text not null,
  governorate_code text not null
    references public.shipping_rates (governorate_code) on delete restrict,
  city text not null,
  street text not null,
  building text,
  floor text,
  apartment text,
  notes text,
  latitude numeric(9, 6) check (latitude is null or (latitude >= -90 and latitude <= 90)),
  longitude numeric(9, 6) check (longitude is null or (longitude >= -180 and longitude <= 180)),
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- At most one default address per user.
create unique index addresses_one_default_per_user
  on public.addresses (user_id)
  where is_default;

-- ---------------------------------------------------------------------------
-- Wishlist + cart
-- ---------------------------------------------------------------------------

create table public.wishlist_items (
  user_id uuid not null references auth.users (id) on delete cascade,
  product_id uuid not null references public.products (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, product_id)
);

create table public.cart_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  product_id uuid not null references public.products (id) on delete cascade,
  variant_id uuid references public.product_variants (id) on delete cascade,
  quantity int not null check (quantity > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- NULLS NOT DISTINCT so the same product without a variant can only appear
  -- once per cart (plain UNIQUE would treat two NULL variant_ids as distinct).
  unique nulls not distinct (user_id, product_id, variant_id)
);

-- A cart line's variant must belong to that line's product. FKs alone cannot
-- express this, hence the trigger. place_order re-validates under lock.
create or replace function public.validate_cart_item_variant()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.variant_id is not null and not exists (
    select 1
    from public.product_variants v
    where v.id = new.variant_id
      and v.product_id = new.product_id
  ) then
    raise exception 'matjary:invalid_variant' using errcode = 'P0001';
  end if;
  return new;
end;
$$;

create trigger cart_items_validate_variant
  before insert or update of product_id, variant_id on public.cart_items
  for each row execute function public.validate_cart_item_variant();

-- ---------------------------------------------------------------------------
-- Promo codes (never exposed to clients; see migration 2)
-- ---------------------------------------------------------------------------

create table public.promo_codes (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  discount_type public.discount_type not null,
  discount_value numeric(12, 2) not null check (discount_value > 0),
  min_order_amount numeric(12, 2) not null default 0 check (min_order_amount >= 0),
  max_discount_amount numeric(12, 2)
    check (max_discount_amount is null or max_discount_amount > 0),
  starts_at timestamptz,
  expires_at timestamptz
    check (expires_at is null or starts_at is null or expires_at > starts_at),
  usage_limit int check (usage_limit is null or usage_limit > 0),
  used_count int not null default 0 check (used_count >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (discount_type <> 'percent' or discount_value <= 100)
);

-- ---------------------------------------------------------------------------
-- Orders, payments, delivery
-- ---------------------------------------------------------------------------

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  status public.order_status not null default 'pending',
  payment_method public.payment_method not null,
  subtotal numeric(12, 2) not null check (subtotal >= 0),
  discount_amount numeric(12, 2) not null default 0 check (discount_amount >= 0),
  shipping_fee numeric(12, 2) not null check (shipping_fee >= 0),
  total numeric(12, 2) not null check (total >= 0),
  promo_code_id uuid references public.promo_codes (id) on delete set null,
  -- Snapshot of the code as redeemed, kept even if the promo row is deleted.
  promo_code text,
  -- Snapshot of the delivery address at order time (built by place_order).
  -- Deliberately not an FK: editing/deleting an address must not rewrite
  -- order history.
  shipping_address jsonb not null,
  notes text,
  placed_at timestamptz not null default now(),
  cancelled_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (discount_amount <= subtotal),
  check (total = subtotal - discount_amount + shipping_fee)
);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  -- SET NULL (not CASCADE): order history survives catalog deletions; the
  -- name/price snapshots below are what the customer actually bought.
  product_id uuid references public.products (id) on delete set null,
  variant_id uuid references public.product_variants (id) on delete set null,
  product_name_ar text not null,
  product_name_en text not null,
  variant_label_ar text,
  variant_label_en text,
  unit_price numeric(12, 2) not null check (unit_price >= 0),
  quantity int not null check (quantity > 0),
  line_total numeric(12, 2) not null check (line_total >= 0),
  created_at timestamptz not null default now(),
  check (line_total = unit_price * quantity)
);

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  -- 'cash_on_delivery' or 'paymob' (test mode) for now.
  provider text not null,
  method public.payment_method not null,
  status public.payment_status not null default 'pending',
  amount numeric(12, 2) not null check (amount >= 0),
  provider_reference text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.delivery_tracking (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders (id) on delete cascade,
  status public.delivery_status not null default 'pending',
  courier_name text,
  courier_phone text,
  latitude numeric(9, 6) check (latitude is null or (latitude >= -90 and latitude <= 90)),
  longitude numeric(9, 6) check (longitude is null or (longitude >= -180 and longitude <= 180)),
  estimated_delivery_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Indexes (FK lookups + the app's list/filter queries)
-- ---------------------------------------------------------------------------

create index categories_active_sort_idx
  on public.categories (is_active, sort_order);

create index products_category_idx on public.products (category_id);
create index products_active_featured_idx
  on public.products (is_active, is_featured);
create index products_active_price_idx
  on public.products (is_active, price);

create index product_variants_product_idx
  on public.product_variants (product_id);
create index product_variants_product_active_idx
  on public.product_variants (product_id, is_active);

create index shipping_rates_active_idx on public.shipping_rates (is_active);

create index addresses_user_idx on public.addresses (user_id);
create index addresses_governorate_idx on public.addresses (governorate_code);

create index wishlist_items_product_idx on public.wishlist_items (product_id);

create index cart_items_user_idx on public.cart_items (user_id);
create index cart_items_product_idx on public.cart_items (product_id);
create index cart_items_variant_idx on public.cart_items (variant_id);

create index promo_codes_active_expiry_idx
  on public.promo_codes (is_active, expires_at);

create index orders_user_idx on public.orders (user_id);
create index orders_user_status_idx on public.orders (user_id, status);
create index orders_status_placed_idx on public.orders (status, placed_at desc);
create index orders_promo_code_idx on public.orders (promo_code_id);

create index order_items_order_idx on public.order_items (order_id);
create index order_items_product_idx on public.order_items (product_id);
create index order_items_variant_idx on public.order_items (variant_id);

create index payments_order_idx on public.payments (order_id);
create index payments_status_idx on public.payments (status);

create index delivery_tracking_status_idx on public.delivery_tracking (status);

-- ---------------------------------------------------------------------------
-- updated_at triggers
-- ---------------------------------------------------------------------------

create trigger categories_set_updated_at
  before update on public.categories
  for each row execute function public.set_updated_at();

create trigger products_set_updated_at
  before update on public.products
  for each row execute function public.set_updated_at();

create trigger product_variants_set_updated_at
  before update on public.product_variants
  for each row execute function public.set_updated_at();

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

create trigger shipping_rates_set_updated_at
  before update on public.shipping_rates
  for each row execute function public.set_updated_at();

create trigger addresses_set_updated_at
  before update on public.addresses
  for each row execute function public.set_updated_at();

create trigger cart_items_set_updated_at
  before update on public.cart_items
  for each row execute function public.set_updated_at();

create trigger promo_codes_set_updated_at
  before update on public.promo_codes
  for each row execute function public.set_updated_at();

create trigger orders_set_updated_at
  before update on public.orders
  for each row execute function public.set_updated_at();

create trigger payments_set_updated_at
  before update on public.payments
  for each row execute function public.set_updated_at();

create trigger delivery_tracking_set_updated_at
  before update on public.delivery_tracking
  for each row execute function public.set_updated_at();

-- Trigger functions are not API surface: nobody should call them directly.
-- (Trigger firing does not need EXECUTE privilege for the acting role.)
revoke all on function public.set_updated_at() from public, anon, authenticated;
revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.validate_cart_item_variant()
  from public, anon, authenticated;
