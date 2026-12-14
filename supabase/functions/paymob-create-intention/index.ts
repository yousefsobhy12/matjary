// paymob-create-intention: starts (or retries) Paymob payment
// for one unpaid order.
//
// Trust model: the app sends only the order id. The amount,
// method and billing data are read from the order row with
// the service role, the caller must own the order, and the
// Paymob secret key lives only in function secrets. The app
// receives the public key + one-off client secret the SDK
// opens with — never anything that can move money.
//
// Secrets (function secrets, see docs/payments.md):
//   PAYMOB_SECRET_KEY, PAYMOB_PUBLIC_KEY,
//   PAYMOB_CARD_INTEGRATION_ID, PAYMOB_WALLET_INTEGRATION_ID
// The wallet id is optional in code: without it, wallet
// orders answer payment_not_configured instead of failing
// obscurely at Paymob.
import {
  isUuid,
  normalizeEgyptianPhone,
  sanitizedProviderError,
  splitName,
  toPiasters,
} from "../_shared/paymob.ts";
import { errorJson, json, projectUrl, serviceClient } from "../_shared/supabase.ts";

const PAYMOB_INTENTION_URL = "https://accept.paymob.com/v1/intention/";

interface OrderRow {
  id: string;
  user_id: string;
  status: string;
  payment_method: string;
  total: number | string;
  shipping_address: Record<string, unknown> | null;
}

function text(value: unknown): string {
  return typeof value === "string" ? value : "";
}

Deno.serve(async (request: Request) => {
  if (request.method !== "POST") {
    return errorJson("method_not_allowed", 405);
  }

  const supabase = serviceClient();

  // The platform verified the JWT (verify_jwt = true); resolve
  // it to the caller so ownership can be checked. A missing or
  // foreign order answers the same 404 either way.
  const authHeader = request.headers.get("Authorization") ?? "";
  const token = authHeader.replace(/^Bearer\s+/i, "");
  const { data: userData, error: userError } = await supabase.auth
    .getUser(token);
  const user = userData?.user;
  if (userError || !user) return errorJson("not_authenticated", 401);

  let orderId: unknown;
  try {
    orderId = (await request.json())?.order_id;
  } catch {
    return errorJson("invalid_request", 400);
  }
  if (!isUuid(orderId)) return errorJson("invalid_request", 400);

  const secretKey = Deno.env.get("PAYMOB_SECRET_KEY");
  const publicKey = Deno.env.get("PAYMOB_PUBLIC_KEY");
  if (!secretKey || !publicKey) {
    return errorJson("payment_not_configured", 503);
  }

  const { data: order, error: orderError } = await supabase
    .from("orders")
    .select("id, user_id, status, payment_method, total, shipping_address")
    .eq("id", orderId)
    .maybeSingle();
  if (orderError) {
    console.error(`order lookup failed: ${orderError.code ?? "unknown"}`);
    return errorJson("provider_error", 502, {
      step: "order_lookup",
      db_code: orderError.code ?? "unknown",
    });
  }
  const row = order as OrderRow | null;
  if (!row || row.user_id !== user.id) {
    return errorJson("order_not_found", 404);
  }
  if (
    row.status !== "pending" ||
    (row.payment_method !== "card" && row.payment_method !== "wallet")
  ) {
    return errorJson("order_not_payable", 409);
  }

  const integrationEnv = row.payment_method === "card"
    ? "PAYMOB_CARD_INTEGRATION_ID"
    : "PAYMOB_WALLET_INTEGRATION_ID";
  const integrationId = Number(Deno.env.get(integrationEnv));
  if (!Number.isInteger(integrationId) || integrationId <= 0) {
    return errorJson("payment_not_configured", 503);
  }

  // Already paid (a late webhook from an earlier attempt):
  // refuse a second charge; the app re-reads the payment row
  // and shows the paid success screen.
  const { data: paidRows } = await supabase
    .from("payments")
    .select("id")
    .eq("order_id", row.id)
    .eq("status", "paid")
    .limit(1);
  if (paidRows && paidRows.length > 0) {
    return errorJson("order_already_paid", 409);
  }

  // The attempt row: reuse place_order's pending row for the
  // first attempt; any later attempt inserts a fresh row so
  // attempts stay as history. A row that was already sent to
  // Paymob (attempt_reference stamped, or an intention
  // recorded) is never reused: Paymob requires
  // special_reference to be unique per intention — reusing
  // the order id made every retry fail with HTTP 400
  // "merchant_order_id: An Order with ref ... already
  // exists" (found live 2026-12-14). Each attempt therefore
  // sends its own payments.id as special_reference, and the
  // webhook maps that back to the attempt row and its order.
  // Attempts are separate transactions seconds apart, so
  // created_at ordering is unambiguous (id is a random uuid).
  const { data: latestRows } = await supabase
    .from("payments")
    .select("id, status, provider_reference, metadata")
    .eq("order_id", row.id)
    .eq("provider", "paymob")
    .order("created_at", { ascending: false })
    .limit(1);
  const latest = latestRows?.[0];
  let paymentId: string;
  const latestMetadata =
    (latest?.metadata as Record<string, unknown> | null) ?? null;
  if (
    latest && latest.status === "pending" &&
    !latest.provider_reference &&
    !latestMetadata?.intention_id &&
    !latestMetadata?.attempt_reference
  ) {
    paymentId = latest.id;
  } else {
    const { data: inserted, error: insertError } = await supabase
      .from("payments")
      .insert({
        order_id: row.id,
        provider: "paymob",
        method: row.payment_method,
        status: "pending",
        amount: row.total,
      })
      .select("id")
      .single();
    if (insertError || !inserted) {
      console.error(
        `payment insert failed: ${insertError?.code ?? "unknown"}`,
      );
      return errorJson("provider_error", 502, {
        step: "payment_insert",
        db_code: insertError?.code ?? "unknown",
      });
    }
    paymentId = inserted.id;
  }

  // Stamp the attempt before calling Paymob: if the response
  // is lost after Paymob created the intention, the next
  // retry must still use a fresh row/reference, not collide
  // with the reference Paymob already has.
  const { error: stampError } = await supabase
    .from("payments")
    .update({ metadata: { attempt_reference: paymentId } })
    .eq("id", paymentId);
  if (stampError) {
    console.error(`payment stamp failed: ${stampError.code ?? "unknown"}`);
    return errorJson("provider_error", 502, {
      step: "payment_stamp",
      db_code: stampError.code ?? "unknown",
    });
  }

  const address = row.shipping_address ?? {};
  const { firstName, lastName } = splitName(text(address.recipient_name));
  const amountPiasters = toPiasters(Number(row.total));

  let intentionResponse: Response;
  try {
    intentionResponse = await fetch(PAYMOB_INTENTION_URL, {
      method: "POST",
      headers: {
        "Authorization": `Token ${secretKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        amount: amountPiasters,
        currency: "EGP",
        // One integration per order: the method was picked at
        // checkout and recorded on the order, so the SDK opens
        // straight on card or wallet.
        payment_methods: [integrationId],
        items: [{
          name: `Matjary order ${row.id.slice(0, 8).toUpperCase()}`,
          amount: amountPiasters,
          quantity: 1,
        }],
        billing_data: {
          first_name: firstName,
          last_name: lastName,
          email: user.email ?? "customer@matjary.app",
          phone_number: normalizeEgyptianPhone(text(address.phone)),
          city: text(address.city) || "NA",
          street: text(address.street) || "NA",
          building: text(address.building) || "NA",
          floor: text(address.floor) || "NA",
          apartment: text(address.apartment) || "NA",
          state: text(address.governorate_name_en) || "NA",
          country: "EG",
        },
        // Returned as obj.order.merchant_order_id in the
        // processed callback: the attempt row id, unique per
        // intention as Paymob requires; the webhook maps it
        // to this attempt and its order.
        special_reference: paymentId,
        extras: { order_id: row.id, payment_id: paymentId },
        expiration: 3600,
        // Per-intention webhook. redirection_url is deliberately
        // NOT set: with the mobile SDK the response callback is
        // Paymob's post_pay, configured on the integration.
        notification_url: `${projectUrl()}/functions/v1/paymob-webhook`,
      }),
    });
  } catch {
    console.error("paymob intention fetch failed: network error");
    return errorJson("provider_error", 502, {
      provider_status: 0,
      provider_detail: "network error reaching Paymob",
    });
  }

  if (intentionResponse.status !== 201) {
    // Sanitized provider detail (field paths/messages, with
    // emails/phones/keys redacted) so a 401 bad-key failure
    // is distinguishable from a 400 payload failure in logs
    // and in the typed response; the app still maps every
    // provider_error to the same unavailable screen.
    const provider = sanitizedProviderError(
      await intentionResponse.text().catch(() => ""),
    );
    console.error(
      `paymob intention failed: HTTP ${intentionResponse.status}` +
        (provider.code ? ` code=${provider.code}` : "") +
        (provider.detail ? ` detail=${provider.detail}` : ""),
    );
    return errorJson("provider_error", 502, {
      provider_status: intentionResponse.status,
      ...(provider.code ? { provider_code: provider.code } : {}),
      ...(provider.detail ? { provider_detail: provider.detail } : {}),
    });
  }

  const intention = await intentionResponse.json();
  const clientSecret = intention?.client_secret;
  if (typeof clientSecret !== "string" || clientSecret.length === 0) {
    console.error("paymob intention 201 without client_secret");
    return errorJson("provider_error", 502, {
      provider_status: intentionResponse.status,
      provider_detail: "intention response missing client_secret",
    });
  }

  await supabase
    .from("payments")
    .update({
      metadata: {
        attempt_reference: paymentId,
        intention_id: intention.id ?? null,
        intention_order_id: intention.intention_order_id ?? null,
        integration_id: integrationId,
      },
    })
    .eq("id", paymentId);

  return json({ public_key: publicKey, client_secret: clientSecret });
});
