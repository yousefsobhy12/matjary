# Matjary

Matjary (متجري) is an Arabic/English e-commerce app built with Flutter,
backed by Supabase. It is a general store covering fashion, electronics,
home goods, and personal care.

## Status

Early development. Session S1 (project setup) is done: feature-first
structure, core dependencies, and strict lints. The catalog, cart,
checkout, payment, and order tracking are planned in later sessions and
are not implemented yet.

## Tech stack

- Flutter with `material_ui`
- State management: Cubit (`flutter_bloc`)
- Dependency injection: `get_it`
- Navigation: `go_router`
- Error handling: `fpdart` (`Either<Failure, T>`)
- Backend (planned): Supabase (Auth, Postgres with RLS, Storage)
- Tests: `bloc_test`, `mocktail`
- Lints: `very_good_analysis`

## Getting started

```sh
flutter pub get
flutter run
```

Run the checks with:

```sh
flutter analyze
flutter test
```
