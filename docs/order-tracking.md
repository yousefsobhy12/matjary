# Order history and live tracking (S13)

"My orders" and the order details screen, with the order
status and the courier's position updating live — no manual
refresh. Arabic/English with RTL, light/dark, like the rest
of the app.

## What the customer sees

- **My orders** (`/orders`, from the profile tab or the
  checkout success screen): every order newest first, with
  its status, item thumbnails and count, payment method and
  status, total and date. Loading skeleton, empty and
  error-with-retry states, and pull-to-refresh.
- **Order details** (`/orders/:id`): status timeline
  (awaiting confirmation → confirmed → preparing → out for
  delivery → delivered), the tracking map, item snapshots
  (name, variant, price and image as bought), the money
  breakdown with any promo code, payment method/status, and
  the delivery address snapshot.
- **Cancel** is offered only while the order is still
  pending — exactly what the `cancel_order` RPC accepts
  (a paid order is already confirmed by the Paymob webhook,
  so it can no longer be cancelled from the app). Cancelling
  restores stock and promo use server-side.
- Guests never reach these screens: the router sends them
  to sign-in and returns them afterwards.

## How live updates work

Three layers, in order:

1. **Supabase Realtime** on `orders` and
   `delivery_tracking` (both in the `supabase_realtime`
   publication since S4), filtered to the signed-in customer
   / the open order. Row level security applies to change
   events too, so a customer only ever receives their own.
   Each event is treated as a signal to re-read, never as
   data to merge — one parsing path, and missed or
   reordered events are harmless.
2. **Resubscription**: if the channel errors, times out or
   closes, the screen re-reads once and resubscribes after
   a short pause, so it never silently goes stale.
3. **A slow poll** (20 seconds) while the details screen is
   open, as the safety net for anything Realtime cannot see
   — payment attempts are not published, for example.

Leaving a screen cancels its subscription and timers; the
cubits are per-visit factories for exactly that reason.

## The demo courier simulation — read this before production

Matjary has no store admin and no courier app yet (the
admin dashboard is the next project), so nothing would ever
move an order past "confirmed". The tracking screen
therefore carries a clearly labelled **demo simulation**:
one tap plays the store and the courier, stepping the order
confirmed → preparing → shipped (courier moving toward the
delivery pin) → delivered, about every four seconds.

How it stays safe:

- Each step is one call to the `simulate_courier_step` RPC
  (migration `20261214060001_orders_tracking.sql`). Clients
  still have **no direct write access** to `orders` or
  `delivery_tracking` — no UPDATE grants or policies were
  added, so RLS is unchanged.
- The RPC is `security definer`, checks `auth.uid()`, and
  only ever advances **the caller's own** order; another
  customer's order reads as not found.
- An **unpaid online order cannot move**: only the Paymob
  webhook confirms it. Cash-on-delivery orders can, because
  the simulation is playing the store accepting them.
- Delivered or cancelled orders refuse
  (`matjary:simulation_not_available`).
- The courier it invents (name, phone, position, ETA) is
  written to the real `delivery_tracking` row in the real
  shape, so Realtime, the map and the timeline all exercise
  production paths. The phone number is an obvious demo
  number.

**Production warning:** this function lets a customer
advance their own order, which is exactly right for a demo
and exactly wrong for a real store. Before real orders
depend on this backend, drop `simulate_courier_step` (or
gate it behind an admin/courier role) and let the store
admin / courier app write `orders.status` and
`delivery_tracking` instead. The app side needs no change:
it only reads and subscribes.

## Order-item image snapshots

Order history thumbnails come from
`order_items.product_image_path`, snapshotted by
`place_order` next to the existing name/price snapshots
(S13 migration, with a backfill for older orders). Editing
or deleting a catalog product therefore never breaks an old
order's history.

## Verification

`supabase/tests/verify_s13.sql` runs in one rolled-back
transaction and checks the image snapshot, the full
simulation sequence with the courier closing on the pin,
and every guard rail above (delivered/cancelled/unpaid
refusals, another user's order invisible). Expect every
result row to say `pass`.
