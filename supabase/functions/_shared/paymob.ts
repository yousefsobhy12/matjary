// Pure Paymob helpers shared by the Edge Functions, kept free
// of Deno/Supabase imports so they are unit-testable anywhere.
//
// Shapes follow the official docs (developers.paymob.com):
// Create Intention, transaction processed callback, and the
// HMAC transaction callback field order. Amounts Paymob sees
// are integer piasters; the database stores EGP numeric(12,2).

/** EGP amount (database) to integer piasters (Paymob). */
export function toPiasters(amountEgp: number): number {
  return Math.round(amountEgp * 100);
}

/**
 * Splits a recipient name for billing_data, which requires
 * first_name and last_name (each max 50 chars). A single-word
 * name repeats as the last name rather than failing payment.
 */
export function splitName(fullName: string): {
  firstName: string;
  lastName: string;
} {
  const parts = fullName.trim().split(/\s+/).filter(Boolean);
  const firstName = (parts[0] ?? "Matjary").slice(0, 50);
  const lastName = (parts.slice(1).join(" ") || firstName).slice(0, 50);
  return { firstName, lastName };
}

/**
 * Egyptian phone in the +20 form billing_data expects. The
 * checkout already validates 01xxxxxxxxx / +20 forms; this
 * only normalizes, it does not validate.
 */
export function normalizeEgyptianPhone(phone: string): string {
  const digits = phone.replace(/[^\d+]/g, "");
  if (digits.startsWith("+20")) return digits;
  if (digits.startsWith("20")) return `+${digits}`;
  if (digits.startsWith("0")) return `+20${digits.slice(1)}`;
  return digits;
}

/** The transaction object of a processed callback (`obj`). */
export interface PaymobTransaction {
  id?: unknown;
  pending?: unknown;
  amount_cents?: unknown;
  success?: unknown;
  is_refunded?: unknown;
  is_voided?: unknown;
  integration_id?: unknown;
  currency?: unknown;
  order?: { id?: unknown; merchant_order_id?: unknown } | null;
  source_data?: {
    pan?: unknown;
    type?: unknown;
    sub_type?: unknown;
  } | null;
  data?: { txn_response_code?: unknown; message?: unknown } | null;
  [key: string]: unknown;
}

// The 20 signed fields of the processed callback, in the
// exact documented order. Nested fields are read through
// their parents; values concatenate with no separator.
const HMAC_FIELDS: ReadonlyArray<readonly [string, string?]> = [
  ["amount_cents"],
  ["created_at"],
  ["currency"],
  ["error_occured"],
  ["has_parent_transaction"],
  ["id"],
  ["integration_id"],
  ["is_3d_secure"],
  ["is_auth"],
  ["is_capture"],
  ["is_refunded"],
  ["is_standalone_payment"],
  ["is_voided"],
  ["order", "id"],
  ["owner"],
  ["pending"],
  ["source_data", "pan"],
  ["source_data", "sub_type"],
  ["source_data", "type"],
  ["success"],
];

function hmacValue(value: unknown): string {
  // Numbers as-is, booleans lowercase, null/missing as empty
  // (the documented stringification; created_at is used
  // exactly as received, never reformatted).
  if (value === null || value === undefined) return "";
  if (typeof value === "boolean") return value ? "true" : "false";
  return String(value);
}

/** The exact string Paymob HMAC-signs for a transaction. */
export function hmacFieldString(obj: PaymobTransaction): string {
  let result = "";
  for (const [field, nested] of HMAC_FIELDS) {
    const parent = obj[field] as Record<string, unknown> | null | undefined;
    result += hmacValue(nested ? parent?.[nested] : obj[field]);
  }
  return result;
}

/** Lowercase hex HMAC-SHA512 of [message] under [secret]. */
export async function hmacSha512Hex(
  secret: string,
  message: string,
): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-512" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(message),
  );
  return [...new Uint8Array(signature)]
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

/** Constant-time string comparison for HMAC digests. */
export function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

/** Verifies a processed callback's `?hmac=` signature. */
export async function verifyTransactionHmac(
  obj: PaymobTransaction,
  receivedHmac: string | null,
  secret: string,
): Promise<boolean> {
  if (!receivedHmac) return false;
  const expected = await hmacSha512Hex(secret, hmacFieldString(obj));
  return timingSafeEqual(expected, receivedHmac.toLowerCase());
}

/** How a transaction settles a `payments` row. */
export type PaymentSettlement = "paid" | "failed" | "pending" |
  "refunded" | "cancelled";

/**
 * Maps a transaction to the payment_status it settles.
 * Refund/void callbacks arrive on the same endpoint after
 * the original payment; pending stays pending (never paid).
 */
export function settlementFor(obj: PaymobTransaction): PaymentSettlement {
  if (obj.is_refunded === true) return "refunded";
  if (obj.is_voided === true) return "cancelled";
  if (obj.success === true && obj.pending !== true) return "paid";
  if (obj.pending === true) return "pending";
  return "failed";
}

/** A uuid as Postgres generates them, for input validation. */
export function isUuid(value: unknown): value is string {
  return typeof value === "string" &&
    /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i
      .test(value);
}
