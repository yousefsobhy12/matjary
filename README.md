# Matjary

Matjary (متجري) is an Arabic/English e-commerce app built with Flutter,
backed by Supabase. It is a general store covering fashion, electronics,
home goods, and personal care.

## Status

Early development. Done so far: project setup, design tokens and
glass surfaces, Arabic/English localization with the app shell, the
Supabase backend (schema, RLS, order RPCs, seed), and auth with a
basic profile. The catalog, cart, checkout, payment, and order
tracking are planned in later sessions and are not implemented yet.

## Tech stack

- Flutter with `material_ui`
- State management: Cubit (`flutter_bloc`)
- Dependency injection: `get_it`
- Navigation: `go_router`
- Error handling: `fpdart` (`Either<Failure, T>`)
- Backend: Supabase (Auth, Postgres with RLS, Storage)
- Tests: `bloc_test`, `mocktail`
- Lints: `very_good_analysis`

## Getting started

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>
```

Only the publishable key goes to the app, via `--dart-define`; never
the service-role key. Without the defines the app opens for guest
browsing and account actions report the missing configuration.

Demo account (one tap from the login screen, intentionally public):
`demo@matjary.app` / `MatjaryDemo123!`.

Run the checks with:

```sh
flutter analyze
flutter test
```
