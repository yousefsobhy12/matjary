# Matjary — Case Study

## The brief I set myself

Build an e-commerce app that could convince a store owner to hire me — not a
set of pretty screens with hard-coded products. The app had to browse, search,
sell, take a test payment, and track an order against a real backend, in Arabic
RTL and English, on a zero budget. Spanish UI was added later for foreign
clients. Everything had to run on free tiers: Supabase Free, Paymob test mode,
OpenStreetMap, and Brevo's free SMTP relay.

The result is Matjary: 55 seeded products in 7 categories, guest browsing,
account-saved wishlist and cart, promo codes, an address book with map pins,
cash on delivery, Paymob card payment in test mode, realtime order tracking,
email OTP authentication, light/dark themes, and 418 automated tests.

## Decisions that shaped the build

### The backend decides what an order costs

The easiest e-commerce demo lets the app calculate the total and insert an
order row. It is also the easiest one to cheat. In Matjary the app sends only an
address id, a payment method, and an optional promo code. The `place_order`
Postgres RPC locks the cart, product, and variant rows in a deterministic
order, re-prices every line from the catalog, validates the promo under a row
lock, adds the governorate shipping fee, decrements stock, snapshots the
address and items, clears the cart, and creates the payment and tracking rows —
all in one transaction.

That one decision forced the rest of the backend to be honest: prices and stock
are not client-writable, promo codes cannot even be read through the API, and
order history keeps snapshots so editing a product never rewrites a past order.

### Row Level Security as the boundary, proven by attack attempts

RLS is enabled on all 14 tables, with explicit grants rather than inherited
ones. Guests read the active catalog; customers touch only their own rows;
orders, payments, and tracking are read-only from the app. Writing the policies
was not enough, so the hardening session added a rolled-back SQL script that
simulates a guest and a second account trying to reach the first account's
profile, addresses, cart, wishlist, orders, and payments. All 42 checks pass,
including the owner still being able to use their own data.

### The webhook settles payments, not the screen

A payment screen can lie, time out, or be closed at the wrong moment. Matjary's
checkout therefore treats the Paymob SDK result as a hint only. An Edge
Function creates the payment intention with the secret key, and a second Edge
Function verifies Paymob's HMAC signature, checks the amount and currency
against the order row, and settles the payment. The app polls its own payment
row until the webhook lands.

Retries were designed as carefully as success: each attempt gets its own
Paymob reference and payment row for the same order, stock is never decremented
twice, and abandoning an unpaid attempt restores the cart exactly once through
an idempotent RPC. If the webhook settled while the screen showed a failure,
the abandon path refuses and the app shows success instead.

### Realtime tracking without pretending the courier is real

Order status and courier position arrive through Supabase Realtime, with
resubscription and a 20-second polling fallback. There is no admin dashboard or
courier app yet, so a clearly labelled demo simulation advances the customer's
own order through a guarded RPC. The tracking data is written in the real
shape, so the map, timeline, and realtime paths are production paths — only the
driver is imaginary. The RPC is documented as demo-only and must be removed or
admin-gated before real orders depend on the backend.

### Arabic first, then English, then Spanish

Arabic is not a translation layer added at the end. Layout uses directional
padding and alignment throughout, prices and plural forms follow the locale,
and search normalizes Arabic letter variants in both the app and the database,
so «ايفون» finds «آيفون». Spanish covers the full UI; product names fall back
to English and the store remains Egyptian in currency and shipping, which the
README states plainly instead of implying a Spanish storefront.

### OTP codes instead of email links

A mobile app should not send its users to a browser to confirm an account.
Sign-up and password reset both use a designed 6-digit email code entered in
the app, sent through Brevo's free SMTP relay with the Matjary brand. The reset
flow keeps the verified recovery session alive if saving the new password
fails, so a consumed code is never asked for twice.

## Trade-offs and honest limits

- **Paymob wallet is blocked on Paymob's side.** Card payment is verified end
  to end in test mode. The test wallet integration exists but is not linked to
  the Intention API, and Paymob allows only one test wallet integration, so the
  app honestly answers “payment unavailable” for wallet attempts. Retrying that
  fix was deferred rather than blocking the whole project.
- **No pay-again button in order history.** Retrying works from the payment
  result screen. Leaving an unpaid attempt cancels it and restores the cart,
  which is safe, but a customer cannot reopen an abandoned online order later
  and pay it.
- **The demo APK is debug-signed.** It installs for evaluation; a Play Store
  release needs a private keystore and signing config.
- **Email deliverability is interim.** Brevo's free relay sends from a verified
  address without a custom domain. A real store needs its own domain with
  SPF/DKIM.
- **Android first.** iOS and web targets do not exist yet. The backend and
  feature structure do not block them, but claiming them would be dishonest.

## What I would build next

1. The admin dashboard in Flutter Web on the same Supabase backend — products,
   orders, and the real store/courier writes that replace the demo simulation.
2. Pay-again for unpaid online orders, once the abandon/restore rules are
   extended to cover it safely.
3. Push notifications for order status, using the realtime events already in
   place.
4. A production pass: live Paymob keys, release signing, custom email domain,
   and removing the simulation RPC.

## Numbers

- 17 build sessions, from design tokens to this release pass
- 14 Postgres tables, RLS on every one, 42 cross-user access checks
- 55 products, 7 categories, 27 governorate shipping rates
- 350 UI strings in each of Arabic, English, and Spanish
- 418 automated tests; `flutter analyze` clean
- Zero budget: Supabase Free, Paymob test mode, OpenStreetMap, Brevo free SMTP
