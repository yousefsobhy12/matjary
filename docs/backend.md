# Matjary backend (Supabase)

Backend for the Matjary e-commerce app: Postgres schema, row level security,
order RPCs, product-image storage and realtime order tracking on Supabase
(Free plan, `eu-central-1` — budget is zero, free tiers only).

Project settings this design assumes:

- Data API enabled.
- Automatic API grants for new tables **disabled** — so migrations grant
  table privileges explicitly; nothing is exposed by accident.
- Automatic RLS on new tables **enabled** — migrations still enable RLS
  explicitly per table, so they are correct on any configuration.

## Schema overview

Migrations live in `supabase/migrations/` and run in filename order:

| File | Contents |
| --- | --- |
| `20261209190001_schema.sql` | Enums, tables, indexes, `updated_at` triggers, profile auto-create trigger, cart variant validation trigger |
| `20261209190002_rls_grants.sql` | RLS enablement, policies, explicit grants |
| `20261209190003_rpcs.sql` | `place_order`, `cancel_order`, `validate_promo_code` |
| `20261209190004_storage_realtime.sql` | Public `product-images` bucket (no client policies: direct file URLs only, no listing), realtime for `orders` and `delivery_tracking` |
| `20261210180001_search_normalization.sql` | Arabic/English search normalization columns and indexes |
| `20261213230001_paymob_payments.sql` | Unique Paymob transaction reference (webhook idempotency) and latest-attempt index |
| `20261214020001_abandon_unpaid_order.sql` | Leaving an unpaid payment restores the cart exactly once |
| `20261214040001_service_role_payment_grants.sql` | Payment-table privileges for the Edge Functions' role |
| `20261214060001_orders_tracking.sql` | Order-item image snapshot (+ `place_order` refresh and backfill) and the demo `simulate_courier_step` RPC |
| `20261215180001_security_hardening.sql` | S16 audit fixes: search function not client-executable, bucket size/mime caps, no inherited client privileges on future tables, input bounds |

Enums: `order_status` (`pending`, `confirmed`, `preparing`, `shipped`,
`delivered`, `cancelled`), `payment_method` (`cash_on_delivery`, `card`,
`wallet`), `payment_status` (`pending`, `paid`, `failed`, `refunded`,
`cancelled`), `discount_type` (`percent`, `fixed`), `delivery_status`
(`pending`, `preparing`, `on_the_way`, `delivered`, `cancelled`).

Tables (money is `numeric(12,2)` EGP everywhere; names/descriptions are
Arabic + English pairs):

| Table | Purpose |
| --- | --- |
| `categories` | Catalog categories (`slug`, `name_ar/en`, `image_path`, `sort_order`, `is_active`) |
| `products` | Products (`category_id`, `slug`, `name_ar/en`, `description_ar/en`, `price`, `compare_at_price`, `stock`, `rating`, `rating_count`, `is_featured`, `is_active`) |
| `product_images` | Image paths in the `product-images` bucket (`storage_path`, `sort_order`; unique per product) |
| `product_variants` | Size/color variants (`sku`, `size`, `color_ar/en`, `price_delta`, own `stock`) |
| `profiles` | One row per auth user, auto-created on sign-up (`full_name` from user metadata) |
| `shipping_rates` | Per-governorate fee + delivery window, keyed by `governorate_code` |
| `addresses` | User addresses; at most one `is_default` per user (partial unique index) |
| `wishlist_items` | `(user_id, product_id)` primary key |
| `cart_items` | Cart lines; one line per `(user, product, variant)` including the no-variant case (`unique nulls not distinct`); trigger ensures the variant belongs to the product |
| `promo_codes` | Discount codes — never exposed to clients (see RLS) |
| `orders` | Orders with server-computed totals and a `shipping_address` jsonb snapshot |
| `order_items` | Bought-item snapshots (names, variant labels, `unit_price`, `product_image_path` since S13); product/variant FKs are `on delete set null` so history survives catalog deletions |
| `payments` | One pending payment per order at placement (`cash_on_delivery` or `paymob` provider); online retries add attempt rows, settled only by the Paymob webhook (see `docs/payments.md`) |
| `delivery_tracking` | One tracking row per order (courier, coordinates, ETA); realtime-enabled |

Stock model: `products.stock` is **total** availability. A variant order
line checks and decrements both the variant's stock and the product's stock;
a plain line only the product's. Seed/admin data must keep
`products.stock >= sum(product_variants.stock)` for variant products.

## RLS model

RLS is enabled on every table; grants start from `revoke all ... from
public, anon, authenticated` and are then given precisely:

| Tables | anon | authenticated |
| --- | --- | --- |
| `categories`, `products`, `shipping_rates` | `select` active rows | `select` active rows |
| `product_images`, `product_variants` | `select` when variant/parent product active | same |
| `profiles` | — | `select`/`insert`/`update` own row (`id = auth.uid()`) |
| `addresses`, `wishlist_items`, `cart_items` | — | full CRUD on own rows (`user_id = auth.uid()`) |
| `orders`, `order_items`, `payments`, `delivery_tracking` | — | `select` own only (children via their order) |
| `promo_codes` | — | — (no grants, no policies) |

Consequences worth remembering:

- Catalog writes and order writes are impossible from the app. Orders are
  created/cancelled only through the RPCs below, so prices, totals and stock
  are always computed server-side.
- Promo codes cannot be listed or probed through the API; they are checked
  only inside the security-definer RPCs.
- `service_role` bypasses RLS by design. That key is for local scripts and
  the dashboard only — never in the app, the repo, or chat.
- Addresses (S14): the profile address book and checkout share the
  `addresses` rows. The app keeps exactly one default per account —
  setting a new default clears the old one first (the partial unique
  index is the backstop), the first address becomes default
  automatically, and deleting the default promotes the most recently
  updated remaining address. A new address at checkout is always a
  new row, never an overwrite of the default. No S14 migration was
  needed; `supabase/tests/verify_s14.sql` proves the columns, index,
  policy and grants the UI relies on (7/7 live, 2026-12-14).

## RPC contracts

All RPCs are `security definer` with `set search_path = public`, execute
revoked from `public`/`anon` and granted to `authenticated` only. Call them
from the app with `supabase.rpc(...)`.

Failures raise SQLSTATE `P0001` with a stable machine-readable message
`matjary:<code>`. Map codes to localized UI strings; never show raw errors.

| Code | Meaning |
| --- | --- |
| `matjary:not_authenticated` | No signed-in user |
| `matjary:address_not_found` | Address missing or not owned by the caller |
| `matjary:cart_empty` | Nothing to order |
| `matjary:product_unavailable` | A cart product is inactive |
| `matjary:invalid_variant` | Variant inactive or does not belong to the product |
| `matjary:invalid_price` | `price + price_delta` would be negative (bad catalog data) |
| `matjary:insufficient_stock` | Variant and/or product stock below the requested quantity |
| `matjary:invalid_promo_code` | Unknown, inactive, out of window, below minimum, or usage limit reached |
| `matjary:shipping_unavailable` | No active shipping rate for the address governorate |
| `matjary:order_not_found` | Order missing or not owned by the caller |
| `matjary:order_not_cancellable` | Order is no longer `pending` |
| `matjary:simulation_not_available` | Demo courier simulation cannot advance this order (finished, or unpaid online) |

### `place_order(p_address_id uuid, p_payment_method payment_method, p_promo_code text = null, p_notes text = null) returns uuid`

One transaction: validates the address and cart, locks cart/product/variant
rows in deterministic id order (deadlock-safe), re-prices every line from
the catalog, validates and applies the promo code under a row lock
(percent or fixed, `max_discount_amount` cap, never more than the subtotal),
adds the governorate shipping fee, then inserts the order (with address
snapshot), item snapshots, a pending payment (`cash_on_delivery` provider
for COD, otherwise `paymob`), a pending `delivery_tracking` row, decrements
stock, increments promo `used_count`, clears the cart and returns the new
order id. A blank promo string means "no promo". The client never sends
prices or totals.

### `cancel_order(p_order_id uuid) returns void`

Only the owner, only while `pending`. Restores variant + product stock from
the item snapshots, decrements promo `used_count` (floor 0), marks the order
`cancelled` with `cancelled_at`, cancels the pending payment and the
delivery tracking row.

### `simulate_courier_step(p_order_id uuid) returns jsonb` (demo only)

Advances the caller's own order one delivery step with a simulated
courier (pending → confirmed → preparing → shipped with the courier
closing on the delivery pin → delivered), writing `delivery_tracking`
so Realtime subscribers see it move. Owner only; unpaid online orders
and finished orders refuse. This stands in for the store admin and
courier app that do not exist yet — **drop or admin-gate it before
production use**. Full story in `docs/order-tracking.md`.

### `validate_promo_code(p_code text, p_subtotal numeric) returns table(is_valid boolean, discount_amount numeric, message text)`

Read-only checkout UX check. Invalid codes return
`(false, 0, 'matjary:invalid_promo_code')` instead of raising; valid ones
return `(true, <discount>, 'matjary:ok')` with the same cap rules as
`place_order`. It does not reserve the code — `place_order` re-validates
under lock, so a code can still be rejected at order time.

## Applying the backend

Option A — dashboard SQL editor (no CLI needed): paste and run, in order,
each file in `supabase/migrations/` (filename order), then
`supabase/seed.sql`. Run each file as one script; do not reorder.

Option B — Supabase CLI, if the project is linked locally:

```powershell
supabase link --project-ref <project-ref>
supabase db push
```

`db push` applies pending migrations only; seed data is separate
(`supabase db reset` replays migrations + `seed.sql` on a local stack, and
must never be pointed at the hosted project).

Then verify (see below) before wiring the app.

## Product images

Images live in the public `product-images` storage bucket;
`product_images.storage_path` (and `categories.image_path`) store bucket
paths like `products/<slug>/1.webp`, never full URLs. The app builds the
public URL from the project URL + bucket + path. Clients can only read;
uploads use the service-role key from a local script only.

Upload script: `scripts/upload_product_images.py`, driven by the manifest
`supabase/seed-images.json`. Set the environment variables locally in
PowerShell (one command group per line), run it, then remove the key from
the session. The key value is pasted by you, locally only — never commit it,
never put it in the app, never paste it into chat:

```powershell
$env:SUPABASE_URL = "https://<project-ref>.supabase.co"
$env:SUPABASE_SERVICE_ROLE_KEY = "<paste-service-role-key-locally>"
python scripts/upload_product_images.py
Remove-Item Env:SUPABASE_SERVICE_ROLE_KEY
```

## App configuration

The Flutter app receives only the public project URL and the publishable
(anon) key, via `--dart-define` — RLS is what protects the data:

```powershell
flutter run --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>
```

Never pass the service-role key to the app, in any build flavor.
Without both defines the app still opens for guest browsing and
account actions report the missing configuration instead of crashing.

## Auth configuration (S5)

Email + password auth, with these project settings (Supabase
dashboard → Authentication, or the Management API
`PATCH /v1/projects/<ref>/config/auth`):

- Email provider enabled, sign-ups open, **email confirmation on**
  (`mailer_autoconfirm: false`, `mailer_otp_length: 6`): a new
  account has no session until the 6-digit email OTP is verified
  in the app, then the app signs that session out and lands on
  sign-in. See `docs/auth-email-otp.md` for the template and the
  Brevo free SMTP sender (300 emails/day) and the live template.
- Minimum password length 6 (the app validates the same).
- Redirect allow-list contains exactly `matjary://auth-callback/`
  (trailing slash included — without it the value is silently not
  stored). Password-recovery emails return through
  this deep link; sign-up confirmation uses an OTP, not a link; Android declares a matching intent-filter for the
  `matjary` scheme, and the app routes a recovery session to the
  set-new-password screen.

Sign-up sends `full_name` in the user metadata, which the
`handle_new_user` trigger copies into `profiles`. The app reads and
updates only its own profile row (RLS), and wishlist/cart routes
redirect guests to sign-in while home, catalog and profile stay open.

There is no shared demo account; every tester creates their own
account through the OTP sign-up flow.

## Verification

`supabase/tests/verify_s16.sql` is the S16 cross-user audit
(42 checks, rolled back, run live 2026-12-15): structure
(RLS, policies, bucket caps, RPC execute grants, input
bounds, future-table defaults), a guest who can read the
catalog but nothing personal, and a second signed-in user
who cannot see, edit, delete or forge the first user's
addresses, orders, items, payments, tracking, cart,
wishlist or profile, cannot write prices/stock/orders/
payments or read promo codes, and gets `order_not_found` /
`address_not_found` from every order RPC aimed at someone
else's data — while the owner still sees their own rows.

`supabase/tests/verify_s13.sql` covers the S13 image snapshot and demo
courier simulation the same way (rolled back, every row `pass`).

`supabase/tests/verify_s4.sql` — paste into the dashboard SQL editor after
migrations + seed and run it as one script. It checks RLS/policy counts,
seed counts, the promo-code lockdown, the storage bucket and realtime
publication, then runs a full order flow (sign-up trigger → address/cart →
promo validation → `place_order` → totals/stock/cart assertions →
`cancel_order` → stock restored → oversell rejected) plus anonymous-access
spot checks. Auth is simulated with `set local role` + `request.jwt.claims`
(see the script header), and the whole script runs in a transaction that
ends in `rollback`, so no test data persists. Expect every result row to say
`pass`.
