// Unit tests for the pure Paymob helpers. Run with:
//   deno test supabase/functions/_shared/paymob.test.ts
// No network, no secrets: the HMAC vector uses a throwaway
// secret and a sample-shaped transaction.
import {
  hmacFieldString,
  hmacSha512Hex,
  normalizeEgyptianPhone,
  sanitizedProviderError,
  settlementFor,
  splitName,
  timingSafeEqual,
  toPiasters,
  verifyTransactionHmac,
} from "./paymob.ts";

function assertEquals(actual: unknown, expected: unknown): void {
  if (actual !== expected) {
    throw new Error(`expected ${String(expected)}, got ${String(actual)}`);
  }
}

const sampleTransaction = {
  amount_cents: 5505000,
  created_at: "2026-12-13T22:00:00.000000",
  currency: "EGP",
  error_occured: false,
  has_parent_transaction: false,
  id: 123456789,
  integration_id: 6108015,
  is_3d_secure: true,
  is_auth: false,
  is_capture: false,
  is_refunded: false,
  is_standalone_payment: true,
  is_voided: false,
  order: { id: 987654321, merchant_order_id: "order-uuid" },
  owner: 555,
  pending: false,
  source_data: { pan: "2346", sub_type: "MasterCard", type: "card" },
  success: true,
};

Deno.test("hmac field string follows the documented order", () => {
  assertEquals(
    hmacFieldString(sampleTransaction),
    "5505000" +
      "2026-12-13T22:00:00.000000" +
      "EGP" +
      "false" +
      "false" +
      "123456789" +
      "6108015" +
      "true" +
      "false" +
      "false" +
      "false" +
      "true" +
      "false" +
      "987654321" +
      "555" +
      "false" +
      "2346" +
      "MasterCard" +
      "card" +
      "true",
  );
});

Deno.test("hmac verification accepts the signed sample only", async () => {
  const secret = "test-hmac-secret";
  const signature = await hmacSha512Hex(
    secret,
    hmacFieldString(sampleTransaction),
  );
  assertEquals(
    await verifyTransactionHmac(sampleTransaction, signature, secret),
    true,
  );
  assertEquals(
    await verifyTransactionHmac(
      { ...sampleTransaction, amount_cents: 1 },
      signature,
      secret,
    ),
    false,
  );
  assertEquals(
    await verifyTransactionHmac(sampleTransaction, null, secret),
    false,
  );
});

Deno.test("settlement mapping", () => {
  assertEquals(settlementFor({ success: true, pending: false }), "paid");
  assertEquals(settlementFor({ success: false, pending: true }), "pending");
  assertEquals(settlementFor({ success: false, pending: false }), "failed");
  assertEquals(
    settlementFor({ success: true, pending: false, is_refunded: true }),
    "refunded",
  );
  assertEquals(
    settlementFor({ success: true, pending: false, is_voided: true }),
    "cancelled",
  );
});

Deno.test("amount, name and phone helpers", () => {
  assertEquals(toPiasters(55050), 5505000);
  assertEquals(toPiasters(99.99), 9999);
  assertEquals(splitName("Yousef Sobhy").firstName, "Yousef");
  assertEquals(splitName("Yousef Sobhy").lastName, "Sobhy");
  assertEquals(splitName("Yousef").lastName, "Yousef");
  assertEquals(normalizeEgyptianPhone("01012345678"), "+201012345678");
  assertEquals(normalizeEgyptianPhone("+201012345678"), "+201012345678");
  assertEquals(timingSafeEqual("abc", "abc"), true);
  assertEquals(timingSafeEqual("abc", "abd"), false);
  assertEquals(timingSafeEqual("abc", "abcd"), false);
});

Deno.test("provider error sanitization keeps diagnosis, drops echoes", () => {
  const unauthorized = sanitizedProviderError(
    JSON.stringify({ detail: "Invalid token." }),
  );
  assertEquals(unauthorized.detail, "Invalid token.");

  const validation = sanitizedProviderError(JSON.stringify({
    billing_data: {
      phone_number: ["Phone +201012345678 is invalid for customer@example.com"],
    },
    code: "validation_error",
  }));
  assertEquals(validation.code, "validation_error");
  assertEquals(
    validation.detail?.startsWith("billing_data.phone_number:"),
    true,
  );
  assertEquals(validation.detail?.includes("01012345678"), false);
  assertEquals(validation.detail?.includes("customer@example.com"), false);

  const keyEcho = sanitizedProviderError(
    "bad key sk_test_1234567890abcdef used",
  );
  assertEquals(keyEcho.detail?.includes("sk_test_"), false);
  assertEquals(sanitizedProviderError("").detail, undefined);
});
