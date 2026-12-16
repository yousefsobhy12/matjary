<p align="center">
  <img src="assets/brand/matjary_logo.png" alt="Matjary logo" width="128">
</p>

<h1 align="center">Matjary</h1>

<p align="center">
  <strong>A trilingual e-commerce app built with Flutter and Supabase.</strong><br>
  Arabic RTL, English, and Spanish UI · server-side orders · Paymob test payments · realtime tracking
</p>

**Matjary (متجري)** is a general store for fashion, electronics, home goods,
beauty, sports, groceries, and accessories. It was built as a product-level
portfolio project: guests browse a live catalog, customers keep a wishlist and
cart on their account, check out with a saved address and map pin, pay cash on
delivery or by card through Paymob in test mode, then follow the order on a
live tracking map.

The important part is not only the screens. Prices, stock, discounts, shipping,
and payment settlement are decided by the backend, not trusted from the phone.
Row Level Security protects every table, order creation is one Postgres
transaction, and the Paymob webhook — never the payment screen's own result —
settles an online payment.

> **Try it:** download the demo APK from
> [GitHub Releases](https://github.com/yousefsobhy12/matjary/releases), create
> your own account with the email OTP flow, and place a test order. There is no
> shared demo account. Paymob is in test mode, so no real money moves.

## Demo

<p align="center">
  <img src="docs/matjary-demo.gif" alt="Matjary purchase journey demo" width="300">
</p>

The GIF follows the main journey: home → catalog → product → cart → checkout →
live order tracking. It is assembled from the real screens with sample catalog
data; see [Regenerating the screenshots](#regenerating-the-screenshots).

## Screenshots

| Home (Arabic) | Catalog (Arabic) | Product details |
| --- | --- | --- |
| ![Matjary home in Arabic](docs/screenshots/01-home-ar-light.png) | ![Matjary catalog in Arabic](docs/screenshots/02-catalog-ar-light.png) | ![Matjary product details](docs/screenshots/03-product-ar-light.png) |

| Cart and promo | Checkout | Live tracking |
| --- | --- | --- |
| ![Matjary cart](docs/screenshots/04-cart-ar-light.png) | ![Matjary checkout](docs/screenshots/05-checkout-ar-light.png) | ![Matjary order tracking](docs/screenshots/06-tracking-ar-light.png) |

| Home (English, dark) | Home (Spanish) | Sign in (Arabic) |
| --- | --- | --- |
| ![Matjary home in English dark mode](docs/screenshots/07-home-en-dark.png) | ![Matjary home in Spanish](docs/screenshots/08-home-es-light.png) | ![Matjary sign-in screen](docs/screenshots/09-login-ar-light.png) |

## Features

- **Live catalog** — categories, featured offers, new arrivals, product
  galleries, ratings, discounts, stock, and size/color variants whose price and
  stock follow the selected option.
- **Arabic-aware search** — search normalizes Arabic and English text, so
  spelling variants such as «ايفون» and «آيفون» find the same product. Category,
  price, availability, and rating filters combine with sorting and pagination.
- **Account-saved wishlist and cart** — hearts on product cards, quantities,
  variant-aware cart lines, a navigation badge, and promo codes validated by
  the backend.
- **Checkout that behaves like a store** — saved-address picker, address book,
  OpenStreetMap pin, optional current-location button, governorate shipping
  fees, cash on delivery, and card/wallet options through Paymob test mode.
- **Server-side order creation** — the `place_order` RPC re-prices every line,
  checks and decrements stock, applies the promo under a lock, adds shipping,
  snapshots the address and items, clears the cart, and creates the payment and
  tracking rows in one transaction.
- **Honest payment settlement** — a Supabase Edge Function creates the Paymob
  intention with the secret key; an HMAC-verified webhook settles the payment.
  Failed attempts can retry the same order, and abandoning an unpaid attempt
  restores the cart exactly once.
- **Realtime order tracking** — order status and courier position update through
  Supabase Realtime, with resubscription and a slow polling fallback. The demo
  courier is clearly labelled as a simulation.
- **Email OTP authentication** — sign-up confirmation and password reset use a
  designed 6-digit email code inside the app, not a link.
- **Three languages, two themes** — Arabic RTL, English LTR, and Spanish UI,
  with light/dark/system themes and persisted preferences.
- **Accessibility and polish** — screen-reader labels, 48dp touch targets,
  contrast-checked tokens, large-text checks, skeleton/empty/error states with
  retry, and motion that respects the system reduce-motion setting.

## Architecture

Matjary uses **feature-first, pragmatic Clean Architecture**. A feature is
split into `data`, `domain`, and `presentation` when that separation earns its
keep. The domain layer is pure Dart apart from `fpdart` and `equatable`;
repositories return `Either<Failure, T>` instead of throwing across their
boundary. Use cases exist for real logic — home aggregation, cart totals, and
checkout totals — while simple CRUD goes from Cubit to repository directly.

```mermaid
flowchart TD
    subgraph Presentation
        Pages["Pages & widgets"]
        Cubits["Cubits (flutter_bloc)"]
    end
    subgraph Domain["Domain (pure Dart)"]
        UseCases["Use cases"]
        Entities["Entities"]
        RepoInterfaces["Repository interfaces"]
    end
    subgraph Data
        RepoImpls["Repository implementations"]
        SupabaseData["Supabase data sources"]
        Services["Paymob / location services"]
    end
    subgraph Backend["Supabase backend"]
        Postgres["Postgres + RLS + RPCs"]
        Auth["Auth + email OTP"]
        Storage["Storage product images"]
        Realtime["Realtime tracking"]
        Functions["Edge Functions"]
    end

    Pages --> Cubits
    Cubits --> UseCases
    Cubits --> RepoInterfaces
    UseCases --> Entities
    UseCases --> RepoInterfaces
    RepoImpls -. implements .-> RepoInterfaces
    RepoImpls --> SupabaseData
    RepoImpls --> Services
    SupabaseData --> Postgres
    SupabaseData --> Auth
    SupabaseData --> Storage
    SupabaseData --> Realtime
    Services --> Functions
    Functions --> Postgres
```

### Project structure

```text
lib/
├── core/
│   ├── config/        # Supabase build-time configuration
│   ├── di/            # Manual get_it registration
│   ├── errors/        # Failure types and localized messages
│   ├── l10n/          # Arabic, English, Spanish ARB files
│   ├── preferences/   # Language and theme persistence
│   ├── router/        # go_router, guards, tab shell
│   ├── theme/         # Design tokens and light/dark themes
│   └── widgets/       # Glass surfaces, nav bar, snackbar, logo
├── features/
│   ├── auth/          # Sign in/up, email OTP, password reset
│   ├── home/          # Offers, categories, featured, new arrivals
│   ├── catalog/       # Search, filters, sorting, pagination
│   ├── product/       # Gallery, variants, stock, similar products
│   ├── wishlist/      # Account-saved favorites
│   ├── cart/          # Lines, quantities, promo, totals
│   ├── checkout/      # Addresses, map pin, shipping, payment
│   ├── orders/        # History, details, realtime tracking
│   └── profile/       # Profile, address book, settings
├── app.dart
└── main.dart

supabase/
├── migrations/        # Schema, RLS, RPCs, storage, hardening
├── functions/         # Paymob intention + webhook Edge Functions
├── templates/         # Designed OTP email templates
├── tests/             # Rolled-back SQL verification scripts
└── seed.sql           # 7 categories and 55 Arabic/English products
```

## Tech stack

| Area | Choice |
| --- | --- |
| App | Flutter 3.50.0, Dart 3.14.0, Android first |
| UI | `material_ui`, custom design tokens, glass floating surfaces |
| State management | Cubit (`flutter_bloc`) |
| Navigation | `go_router` with guest guards and return locations |
| Dependency injection | Manual `get_it` registration |
| Errors | `fpdart` `Either<Failure, T>` |
| Backend | Supabase Postgres, Auth, Storage, Realtime, Edge Functions |
| Payments | Paymob Flutter SDK (pinned git dependency), test mode |
| Maps | OpenStreetMap through `flutter_map`; `geolocator` for current location |
| Images | `cached_network_image` with decode and disk-cache caps |
| Localization | ARB files for Arabic, English, and Spanish |
| Tests | `flutter_test`, `bloc_test`, `mocktail`, SQL verification scripts |
| Lints | `very_good_analysis` |

## Backend and security model

- **RLS is enabled on every table.** Guests read only the active catalog;
  signed-in users access only their own profile, addresses, wishlist, cart,
  orders, payments, and tracking rows.
- **Catalog and order writes are not client operations.** Orders are created
  and cancelled only through RPCs, so the app cannot invent a price, discount,
  stock count, or total.
- **Promo codes are not readable through the API.** They are checked inside
  security-definer RPCs and re-validated under a row lock at order time.
- **Order history uses snapshots.** Product names, variant labels, prices, the
  delivery address, and the item image are copied onto the order, so later
  catalog edits do not rewrite old orders.
- **Secrets stay server-side.** The app receives only the Supabase URL and
  publishable key through `--dart-define`. Paymob secret/HMAC values live only
  in Supabase Edge Function secrets.
- **The hardening pass was tested live.** `supabase/tests/verify_s16.sql`
  exercises guest and cross-user access attempts in a rolled-back transaction:
  42 checks, with the other account's data remaining unreachable.

More detail:

- [Backend, schema, RLS, and RPC contracts](docs/backend.md)
- [Paymob payment flow and setup](docs/payments.md)
- [Order history and realtime tracking](docs/order-tracking.md)
- [Email OTP authentication](docs/auth-email-otp.md)
- [Project case study](docs/case-study.md)

## Getting started

You need Flutter 3.50.0 / Dart 3.14.0 or a compatible stable release, plus a
Supabase project with the migrations and seed applied. The backend setup is
documented in [`docs/backend.md`](docs/backend.md); the hosted demo project URL
is `https://knwazdwjqpeuzwdzzkhi.supabase.co`.

Set the publishable key from your Supabase project settings in your shell,
then run the app. In PowerShell, run each block separately:

```powershell
flutter pub get
```

```powershell
$env:SUPABASE_PUBLISHABLE_KEY = Read-Host "Supabase publishable key"
```

```powershell
flutter run --dart-define=SUPABASE_URL=https://knwazdwjqpeuzwdzzkhi.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=$env:SUPABASE_PUBLISHABLE_KEY
```

Only the publishable key belongs in the app. Never pass the service-role key.
Without both defines, the app still opens and explains the missing store
configuration instead of crashing; account and catalog actions stay unavailable
until the backend is configured.

### Checks

```powershell
flutter analyze
```

```powershell
flutter test
```

The normal suite runs **418 tests** (the 9 screenshot generators are skipped
unless explicitly enabled) covering domain rules, repositories,
Cubits, widgets in Arabic/English/Spanish, route guards, accessibility, text
scaling, contrast, ARB parity, payment retry/abandon rules, and order tracking.
SQL scripts under `supabase/tests/` verify the live backend contracts in
rolled-back transactions.

### Regenerating the screenshots

```powershell
flutter test test/screenshots/generate_screenshots_test.dart --update-goldens --dart-define=GENERATE_SCREENSHOTS=true
```

This renders the real screens at phone size with sample data and the bundled
fonts into `docs/screenshots/`. It is skipped in a normal test run. Product
images and map tiles are loaded from the public demo Storage bucket and
OpenStreetMap during generation, so regeneration needs network access; the committed PNG files are what the README
uses.

## Release APK

Pushing a version tag such as `v1.0.0` runs
[`.github/workflows/release.yml`](.github/workflows/release.yml). The workflow
checks the public Supabase build variables, runs analysis and tests, builds the
release APK with the demo backend configuration, and publishes it as a GitHub
Release asset named `matjary-v1.0.0.apk`.

The demo APK is signed with the Flutter template debug key. That makes it
installable for trying the app, but it is **not Play-ready**; a store release
needs a private release keystore and signing configuration.

## Honest limits

- **Paymob is in test mode.** Card payment is verified end to end through the
  webhook. The test wallet integration is not linked to Paymob's Intention API
  on Paymob's side, so wallet payment currently answers unavailable instead of
  completing.
- **The courier is simulated.** `simulate_courier_step` lets a signed-in
  customer advance only their own order so the realtime map can be demonstrated.
  It must be dropped or admin-gated before a real store uses this backend.
- **Spanish is a UI locale.** Product and category names fall back to English,
  and currency, shipping, and governorates remain Egyptian.
- **No pay-again action from order history.** A failed online attempt can retry
  from the payment result screen; an abandoned unpaid online order is cancelled
  and its cart restored instead of remaining payable from My Orders.
- **Android first.** The project has no iOS or web target yet, although the
  feature structure and backend are ready for them.
- **Demo email sender.** Auth email uses Brevo's free SMTP relay with a verified
  sender address. A production store should use its own domain with SPF/DKIM.

## What this project proves

Matjary is the second project in a freelance portfolio sequence: Evolo proved a
polished offline Flutter product; Matjary proves the backend-heavy store work
clients ask for — authentication, database design, RLS, transactions, storage,
payments, maps, realtime updates, localization, accessibility, and tests — on a
zero budget with free tiers only.

Read the short [case study](docs/case-study.md) for the decisions, trade-offs,
and lessons behind the build.
