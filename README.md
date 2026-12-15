# Matjary

Matjary (متجري) is an Arabic/English e-commerce app built with Flutter,
backed by Supabase. It is a general store covering fashion, electronics,
home goods, and personal care.

## Status

Early development. Done so far: project setup, design tokens and
glass surfaces, Arabic/English localization with the app shell, the
Supabase backend (schema, RLS, order RPCs, seed), auth with a basic
profile, the home screen with live catalog data (hero offer,
categories, featured products and new arrivals from Supabase, with
loading, empty and error states), the catalog with Arabic/English
search, category, price, availability and rating filters, sorting,
and pagination, and product details with an image gallery, variant
picker (price and stock follow the chosen variant), rating, and
similar products, plus an account-saved wishlist with hearts on
every product card, an account-saved cart with quantities, a
promo code validated by the backend, and a floating buy bar on the
product page, and checkout: pick one of the account's saved
delivery addresses (the default is pre-selected) or add a new
one with a map pin on OpenStreetMap
(with a my-location button that asks for location permission
only when tapped; the pin can always be dropped manually),
shipping fees by governorate, cash on delivery, and order
confirmation through the `place_order` RPC, which recomputes
prices, stock, discount and shipping server-side, and online
payment by card or mobile wallet through Paymob in test mode:
a Supabase Edge Function creates the payment intention with
the secret key, the official Paymob SDK opens its payment
screen, and an HMAC-verified webhook — never the screen's own
result — settles the order (see `docs/payments.md`), and order
history with live tracking: "My orders" and an order details
screen whose status timeline and courier map update through
Supabase Realtime without a manual refresh, with cancelling
while an order is still pending. The courier feed is a
clearly labelled demo simulation (there is no courier app
yet) that steps the order through the backend RPC — see
`docs/order-tracking.md`, including the production warning,
and the full profile: editable name and Egyptian phone saved
to the account (the profile is the source of truth checkout
pre-fills from), a read-only email, an address book with
several saved addresses (add/edit/delete, one default, the
same form and map pin as checkout), and language/theme
settings that persist across restarts. A polish pass then
covered every screen's loading, empty, error and success
states in Arabic and English (skeleton loading, retry wired
to the real reload, no dead buttons, no hardcoded strings
outside the ARB files), accessibility (screen-reader labels
on every interactive element, including the wishlist heart
on product cards and the cart badge count, 48dp touch
targets, contrast-checked tokens, no overflow at 1.3x/1.5x
text scale), motion that respects the system reduce-motion
setting everywhere (entrances, the offer carousel, page
transitions, glass sheets and confirm dialogs), and
performance (lazy lists and grids, selector-scoped rebuilds,
product images decoded and disk-cached at card size). Saved
addresses can also be edited right from the checkout picker
(the same form, updating the same row), leaving the address
editor with unsaved edits asks first, and Android back
never leaves the app from a screen reached without a stack
under it — order tracking after checkout included — it goes
home instead, while back with a stack pops normally.

## Tech stack

- Flutter with `material_ui`
- State management: Cubit (`flutter_bloc`)
- Dependency injection: `get_it`
- Navigation: `go_router`
- Error handling: `fpdart` (`Either<Failure, T>`)
- Backend: Supabase (Auth, Postgres with RLS, Storage,
  Realtime order tracking)
- Maps: OpenStreetMap tiles via `flutter_map` (no API key),
  behind a picker abstraction a paid provider can replace;
  current location via `geolocator`, behind a service
  interface tests can fake
- Product images: `cached_network_image` (disk-cached)
- Payments: Paymob Flutter SDK (git dependency, pinned) with
  Supabase Edge Functions for intention creation and the
  settlement webhook; secrets live only in function secrets
- Tests: `bloc_test`, `mocktail`
- Lints: `very_good_analysis`

## Getting started

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>
```

Only the publishable key goes to the app, via `--dart-define`; never
the service-role key. Guests can browse the catalog without an
account. Without the defines the app still opens, and the home screen
explains the missing store configuration with a retry instead of
crashing. The same applies to the catalog and product details.

Demo account (one tap from the login screen, intentionally public):
`demo@matjary.app` / `MatjaryDemo123!`.

Run the checks with:

```sh
flutter analyze
flutter test
```
