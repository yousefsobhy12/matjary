// Shared Edge Function plumbing: the service-role client and
// the JSON answer shape the app maps to localized failures.
//
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are injected by
// the platform into every function; they are never set by
// hand and never leave the function. Paymob secrets are read
// from function secrets (see docs/payments.md) by name only.
import { createClient } from "jsr:@supabase/supabase-js@2";

// deno-lint-ignore no-explicit-any
export type ServiceClient = any;

export function serviceClient(): ServiceClient {
  return createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    { auth: { persistSession: false, autoRefreshToken: false } },
  );
}

/** The project URL, for building the webhook notification URL. */
export function projectUrl(): string {
  return (Deno.env.get("SUPABASE_URL") ?? "").replace(/\/$/, "");
}

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

/**
 * A typed error the app understands: `{ error: <code> }`.
 * Codes are stable and carry no provider payload, secret, or
 * customer data.
 */
export function errorJson(
  code: string,
  status: number,
  extra?: Record<string, unknown>,
): Response {
  return json({ error: code, ...extra }, status);
}
