# Payments (Paymob, test mode)

Matjary checkout offers three ways to pay: cash on delivery,
card (Visa/Mastercard), and mobile wallet. Card and wallet go
through **Paymob in test mode** — no real money moves in the
MVP, and the same code goes live by swapping test keys and
integration IDs for live ones.

Status, honestly: card payment is verified end to end in
test mode (order confirmed by the webhook). The test wallet
integration exists in the Paymob dashboard but is not linked
to the Intention API on Paymob's side, so creating a wallet
intention currently fails at Paymob and the app answers
payment unavailable; retrying that fix is deferred to the
end of the project. Nothing in the app or backend can settle
a wallet payment until Paymob links the integration.

## How a payment flows

1. The customer picks card or wallet at checkout and confirms.
   `place_order` creates the order (status `pending`, method
   recorded), decrements stock, clears the cart, and inserts
   one pending `payments` row — exactly like cash on delivery,
   with every amount computed server-side.
2. The app calls the `paymob-create-intention` Edge Function
   with only the order id. The function checks the caller owns
   the order, reads the amount and billing data from the order
   row, creates a Paymob Payment Intention with the secret
   key, and returns only `public_key` + `client_secret`.
3. The official Paymob Flutter SDK opens its payment screen
   with that session, on the single integration matching the
   picked method.
4. Paymob POSTs the transaction processed callback to the
   `paymob-webhook` Edge Function. The function verifies the
   HMAC-SHA512 signature, checks amount/currency against the
   order row, settles the latest pending `payments` row
   (paid/failed/pending/refunded/cancelled), and moves a paid
   order `pending -> confirmed`.
5. The app polls its own `payments` row (RLS) until it
   settles. The SDK screen's own result never settles an
   order: success on screen with no webhook confirmation
   stays honestly "still confirming", with a check-again
   action before any retry.

Retries: a failed/cancelled/unavailable attempt can be paid
again from the result screen ("Try again"). That creates a
new intention and a new `payments` row for the same order —
stock and the cart are never touched twice. Each intention
sends its attempt row id as Paymob's `special_reference`
(Paymob rejects a repeated reference with HTTP 400), and the
webhook maps that reference back to the attempt and order. Attempt history
stays in `payments`; `provider_reference` (the Paymob
transaction id) is unique per provider, which makes webhook
retries idempotent.

Leaving instead of retrying gives the cart back. Continue
shopping, back-to-home and the system back button all run
the same leave rule: for a definitively unpaid attempt
(failed, cancelled, unavailable) the app calls the
`abandon_unpaid_order` RPC, which in one transaction cancels
the pending order, restores stock and the promo count, and
merges the order's items back into the cart — exactly once,
anchored by `orders.cart_restored_at`, however often it is
called. If a paid payment row already exists (the webhook
settled while the screen showed a failure) the RPC refuses
with `order_already_paid` and the app shows success instead.
A still-confirming payment is never cancelled by leaving:
the screen warns first, and leaving anyway keeps the order
pending for the webhook, cart untouched. A paid order's
cart stays empty, as it should.

## Diagnosing "Online payment unavailable"

That screen means `paymob-create-intention` answered a typed
error. A `provider_error` response also carries
`provider_status` (the HTTP status Paymob returned, `0` for a
network failure) and a sanitized `provider_detail` (Paymob's
field paths/messages with emails, phones and keys redacted);
the same line is in the function logs. Reading it: `401`
means the secret key value is wrong or from the other mode
(re-copy `PAYMOB_SECRET_KEY` from the dashboard with Test
mode on — it starts `egy_sk_test_`), `400` means Paymob
rejected the intention payload and the detail names the
field, `5xx` is Paymob-side. The app maps every
`provider_error` to the same unavailable screen either way.

## Where secrets live

Only in Supabase Edge Function secrets. Never in the app, the
repo, or chat. The app only ever sees the publishable
Supabase key, the Paymob public key, and one-off client
secrets.

| Secret | Value |
| --- | --- |
| `PAYMOB_SECRET_KEY` | Dashboard → Settings → API Keys, Test mode (`egy_sk_test_…`) |
| `PAYMOB_PUBLIC_KEY` | Same page (`egy_pk_test_…`) |
| `PAYMOB_HMAC_SECRET` | Same page, HMAC secret |
| `PAYMOB_CARD_INTEGRATION_ID` | `6108015` (VPC card, EGP, test) |
| `PAYMOB_WALLET_INTEGRATION_ID` | `6108030` ("matjary wallet test", UIG wallet, EGP, test) |

Integration IDs are not secrets; they are listed here so the
setup is reproducible. `SUPABASE_URL` and
`SUPABASE_SERVICE_ROLE_KEY` are injected by the platform.

## One-time setup (project owner)

Status on the live Matjary project (2026-12-13): the
migration is applied, both Edge Functions are deployed and
ACTIVE (`paymob-create-intention` with JWT verification on,
`paymob-webhook` with it off), and the two integration-ID
secrets are set. What remains for the owner is only:
setting the three secret values (`PAYMOB_SECRET_KEY`,
`PAYMOB_PUBLIC_KEY`, `PAYMOB_HMAC_SECRET`) in the Supabase
dashboard, the Paymob dashboard callbacks in step 4, and a
full app rebuild (step 5).

For a fresh project, redo all of it:

1. Apply the migration
   `supabase/migrations/20261213230001_paymob_payments.sql`,
   `20261214020001_abandon_unpaid_order.sql` and
   `20261214040001_service_role_payment_grants.sql` (the last
   one grants `service_role` the table privileges the two
   functions need — automatic API grants are off on this
   project, and without it intention creation fails before
   Paymob is ever called)
   (dashboard SQL editor, or `supabase db push` when linked),
   then run `supabase/tests/verify_s12.sql` and
   `supabase/tests/verify_s12_abandon.sql` — every row
   should say `pass`, and it rolls back.
2. Set the five secrets above: Supabase dashboard → Edge
   Functions → Secrets. Paste values there only.
3. Deploy both functions. With the Supabase CLI linked:
   `supabase functions deploy paymob-create-intention` and
   `supabase functions deploy paymob-webhook`. JWT settings
   come from `supabase/config.toml` (webhook verification is
   off because Paymob authenticates with HMAC instead).
4. In the Paymob dashboard (Test mode → Payment
   Integrations), for **both** integrations set:
   - Transaction Response Callback (redirect):
     `https://accept.paymob.com/api/acceptance/post_pay`
     — the mobile SDK depends on this to report its result.
   - Webhook (processed callback):
     `https://knwazdwjqpeuzwdzzkhi.supabase.co/functions/v1/paymob-webhook`
     — the per-intention `notification_url` already points
     here; the dashboard value is the fallback.
5. Rebuild the app fully (new native SDK): `flutter clean`,
   then `flutter pub get`, then run with the usual
   `--dart-define` values. Hot reload is not enough.

## Test credentials (official Paymob docs)

| Method | Number | Name | Expiry | CVV | OTP/PIN |
| --- | --- | --- | --- | --- | --- |
| Mastercard | `5123456789012346` | Test Account | 01/39 | 123 | — |
| Mastercard | `5123450000000008` | Test Account | 01/39 | 123 | — |
| Visa | `4111111111111111` | Test Account | 01/39 | 123 | — |
| Mobile wallet | `01010101010` | — | — | — | MPin `123456`, OTP `123456` |

Honest limits: Paymob does not officially document a
decline-simulation card or a card 3DS OTP for test mode.
Exercise the failure path by cancelling out of the payment
screen (and, for wallets, a wrong OTP) and watch the result
screen offer a retry for the same order. If a card 3DS
screen appears, its test OTP must be confirmed on device.

## Android notes

The SDK is a git dependency pinned to a commit in
`pubspec.yaml` (no pub.dev release). Its official setup is
already applied: JitPack + the plugin's bundled Maven repo in
`android/settings.gradle.kts`, `dataBinding` in
`android/app/build.gradle.kts`, and `MainActivity` extends
`FlutterFragmentActivity` (the SDK presents fragments, as in
its example app). Minimum Android SDK is 23; the app already
targets higher through Flutter's defaults. The project is
Android-only for now, so no iOS setup exists yet.

## Going live later (not in the MVP)

Swap the five secrets for live values, point the live
integrations' callbacks at the same URLs, and re-run the
success/failure checks with a real small payment before
announcing. Nothing in the app changes.
