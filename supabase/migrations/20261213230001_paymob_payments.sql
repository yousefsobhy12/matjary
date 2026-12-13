-- Matjary S12: Paymob payment attempts.
--
-- place_order already inserts one pending `payments` row per
-- order (provider 'paymob' for card/wallet). S12 adds what the
-- webhook needs to settle attempts safely:
--
--   * A Paymob transaction id (payments.provider_reference)
--     can be recorded once per provider. The processed
--     callback is retried by Paymob, and this unique index is
--     what makes settling idempotent even if two deliveries
--     race: the second insert/update fails instead of
--     double-settling the order.
--   * An index for the app's "latest attempt" poll and the
--     webhook's "latest pending attempt" lookup.
--
-- Retry model (documented in docs/payments.md): a failed or
-- cancelled attempt stays as history; paying again inserts a
-- new pending row for the same order. Stock and the cart are
-- touched only by place_order, never by payment retries.
-- A paid order moves pending -> confirmed in the webhook, so
-- cancel_order (pending only) can never cancel a paid order.

create unique index if not exists payments_provider_reference_unique
  on public.payments (provider, provider_reference)
  where provider_reference is not null;

create index if not exists payments_order_created_idx
  on public.payments (order_id, created_at desc);

comment on column public.payments.provider_reference is
  'Provider transaction id (Paymob obj.id as text). Unique per '
  'provider where present: webhook idempotency anchor.';
comment on column public.payments.metadata is
  'Provider attempt details written by the Edge Functions '
  '(intention id, integration id, response code). Never '
  'contains secrets or card data.';
