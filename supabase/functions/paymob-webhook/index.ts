// paymob-webhook: Paymob's transaction processed callback.
// This is the ONLY writer of payment outcomes: the app screen
// and the SDK result never settle an order.
//
// Authentication is the Paymob HMAC (SHA-512 over the 20
// documented fields, ?hmac= query parameter), verified
// fail-closed before anything is read from the payload.
// verify_jwt is off for this function (Paymob has no Supabase
// JWT) — see supabase/config.toml.
//
// Idempotency: Paymob retries deliveries. A transaction id
// already recorded in payments.provider_reference (unique
// per provider, S12 migration) is acknowledged without
// touching anything again.
//
// Secrets: PAYMOB_HMAC_SECRET, plus the integration ids used
// to sanity-check which method processed the transaction.
import {
  isUuid,
  type PaymobTransaction,
  settlementFor,
  toPiasters,
  verifyTransactionHmac,
} from "../_shared/paymob.ts";
import { errorJson, json, serviceClient } from "../_shared/supabase.ts";

function integrationMethod(integrationId: unknown): string | null {
  const card = Number(Deno.env.get("PAYMOB_CARD_INTEGRATION_ID"));
  const wallet = Number(Deno.env.get("PAYMOB_WALLET_INTEGRATION_ID"));
  if (integrationId === card && card > 0) return "card";
  if (integrationId === wallet && wallet > 0) return "wallet";
  return null;
}

Deno.serve(async (request: Request) => {
  if (request.method !== "POST") {
    return errorJson("method_not_allowed", 405);
  }

  const hmacSecret = Deno.env.get("PAYMOB_HMAC_SECRET");
  if (!hmacSecret) return errorJson("payment_not_configured", 503);

  let payload: { type?: unknown; obj?: PaymobTransaction };
  try {
    payload = await request.json();
  } catch {
    return errorJson("invalid_request", 400);
  }

  // Card-token and other callback types share this endpoint;
  // Matjary does not save cards, so they are acknowledged and
  // ignored. Only TRANSACTION settles payments.
  if (payload.type !== "TRANSACTION" || !payload.obj) {
    return json({ ok: true, ignored: true });
  }
  const obj = payload.obj;

  const receivedHmac = new URL(request.url).searchParams.get("hmac");
  const verified = await verifyTransactionHmac(obj, receivedHmac, hmacSecret);
  if (!verified) return errorJson("invalid_hmac", 401);

  // special_reference is the payment attempt row id (unique
  // per intention, as Paymob requires); intentions created
  // before that change sent the order id instead, so both
  // are accepted below.
  const reference = obj.order?.merchant_order_id;
  const transactionId = obj.id;
  if (!isUuid(reference) || transactionId === null || transactionId === undefined) {
    return errorJson("invalid_request", 400);
  }
  const providerReference = String(transactionId);
  const settlement = settlementFor(obj);
  const supabase = serviceClient();

  // Duplicate delivery: already settled, acknowledge quietly.
  const { data: existing } = await supabase
    .from("payments")
    .select("id")
    .eq("provider", "paymob")
    .eq("provider_reference", providerReference)
    .limit(1);
  if (existing && existing.length > 0) {
    return json({ ok: true, duplicate: true });
  }

  // Resolve the attempt row first; fall back to treating the
  // reference as an order id for pre-change intentions.
  const { data: attempt } = await supabase
    .from("payments")
    .select("id, order_id, status, metadata")
    .eq("id", reference)
    .maybeSingle();
  const { data: order } = await supabase
    .from("orders")
    .select("id, status, payment_method, total")
    .eq("id", attempt?.order_id ?? reference)
    .maybeSingle();
  if (!order) {
    // Unknown order (deleted, or another environment sharing
    // the integration): acknowledge so Paymob stops retrying;
    // nothing here can settle it.
    console.error("paymob webhook for unknown order");
    return json({ ok: true, ignored: true });
  }

  // The amount and currency must match the order row, which
  // place_order computed server-side. A mismatch settles
  // nothing and is answered loudly for investigation.
  if (
    obj.currency !== "EGP" ||
    obj.amount_cents !== toPiasters(Number(order.total))
  ) {
    console.error("paymob webhook amount/currency mismatch");
    return errorJson("amount_mismatch", 400);
  }

  const method = integrationMethod(obj.integration_id) ??
    order.payment_method;
  const metadata = {
    paymob_order_id: obj.order?.id ?? null,
    integration_id: obj.integration_id ?? null,
    source_type: obj.source_data?.type ?? null,
    source_sub_type: obj.source_data?.sub_type ?? null,
    txn_response_code: obj.data?.txn_response_code ?? null,
    message: obj.data?.message ?? null,
    is_live: obj.is_live ?? null,
  };

  // Settle the attempt the reference names while it is still
  // pending. Legacy order-id references settle the latest
  // pending attempt. If none is pending (a late callback
  // after cancellation, or a refund of an already-paid
  // attempt), record a fresh row so the outcome is never
  // lost. Attempts are separate transactions seconds apart,
  // so created_at ordering is unambiguous (random uuid ids).
  let pending: { id: string; metadata: Record<string, unknown> | null } |
    undefined;
  if (attempt && attempt.status === "pending") {
    pending = attempt;
  } else if (!attempt) {
    const { data: pendingRows } = await supabase
      .from("payments")
      .select("id, metadata")
      .eq("order_id", order.id)
      .eq("provider", "paymob")
      .eq("status", "pending")
      .order("created_at", { ascending: false })
      .limit(1);
    pending = pendingRows?.[0];
  }

  if (pending) {
    const { error } = await supabase
      .from("payments")
      .update({
        status: settlement,
        method,
        provider_reference: providerReference,
        metadata: { ...(pending.metadata ?? {}), ...metadata },
      })
      .eq("id", pending.id);
    if (error) {
      // Unique provider_reference raced us: the other
      // delivery settled it; this one is a duplicate.
      if (error.code === "23505") return json({ ok: true, duplicate: true });
      console.error(`paymob webhook update failed: ${error.code}`);
      return errorJson("provider_error", 502);
    }
  } else {
    const { error } = await supabase.from("payments").insert({
      order_id: order.id,
      provider: "paymob",
      method,
      status: settlement,
      amount: order.total,
      provider_reference: providerReference,
      metadata,
    });
    if (error) {
      if (error.code === "23505") return json({ ok: true, duplicate: true });
      console.error(`paymob webhook insert failed: ${error.code}`);
      return errorJson("provider_error", 502);
    }
  }

  // Paid moves the order out of pending, which is also what
  // makes it uncancellable. A cancelled order is never
  // resurrected by a late payment callback: the payment row
  // records the money, the order state stays for a human.
  if (settlement === "paid" && order.status === "pending") {
    await supabase
      .from("orders")
      .update({ status: "confirmed" })
      .eq("id", order.id)
      .eq("status", "pending");
  }

  return json({ ok: true, settlement });
});
