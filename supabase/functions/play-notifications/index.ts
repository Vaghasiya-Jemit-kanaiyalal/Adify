import { createClient } from "jsr:@supabase/supabase-js@2";
import { sha256Hex } from "../_shared/auth.ts";
import { errorResponse, jsonResponse, readBoundedJson, requireEnv } from "../_shared/http.ts";

/**
 * Verifies Google Cloud Pub/Sub OIDC JWT (`iss`, `aud`, `email`, `email_verified`)
 * before trusting any RTDN notification (`S-02`). Always re-queries Play API
 * rather than trusting state inside the push body.
 */
async function verifyPubSubOidc(req: Request): Promise<void> {
  const authHeader = req.headers.get("authorization") ?? "";
  if (!authHeader.startsWith("Bearer ")) throw new Error("MISSING_OIDC");
  const token = authHeader.slice(7).trim();

  const expectedAud = requireEnv("PUBSUB_PUSH_AUDIENCE");
  const expectedEmail = requireEnv("PUBSUB_PUSH_SA_EMAIL");

  // Validate signature & claims via Google's tokeninfo endpoint (or pinned JWKS in prod).
  const res = await fetch(`https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(token)}`);
  if (!res.ok) throw new Error("INVALID_OIDC");
  const info = (await res.json()) as Record<string, unknown>;

  const validIss = info.iss === "https://accounts.google.com" || info.iss === "accounts.google.com";
  if (!validIss || info.aud !== expectedAud || info.email !== expectedEmail || info.email_verified !== "true") {
    throw new Error("FORBIDDEN_OIDC");
  }
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") return errorResponse("METHOD_NOT_ALLOWED", 405);
  try {
    await verifyPubSubOidc(req);
    const body = (await readBoundedJson(req, 32768)) as Record<string, unknown>;
    const message = body.message as Record<string, unknown> | undefined;
    const messageId = typeof message?.messageId === "string" ? message.messageId : "";
    const dataB64 = typeof message?.data === "string" ? message.data : "";
    if (!messageId || !dataB64) return errorResponse("INVALID_PUBSUB_MESSAGE", 400);

    const adminClient = createClient(
      requireEnv("SUPABASE_URL"),
      requireEnv("SUPABASE_SERVICE_ROLE_KEY"),
      { auth: { persistSession: false } },
    );

    // Idempotency guard: skip duplicate messageId deliveries
    const { data: seen } = await adminClient
      .from("rtdn_events")
      .select("message_id")
      .eq("message_id", messageId)
      .maybeSingle();
    if (seen) return jsonResponse({ ok: true, duplicate: true });

    const decoded = JSON.parse(atob(dataB64)) as Record<string, unknown>;
    const subNotif = decoded.subscriptionNotification as Record<string, unknown> | undefined;
    const purchaseToken = typeof subNotif?.purchaseToken === "string" ? subNotif.purchaseToken : "";
    const notifType = String(subNotif?.notificationType ?? "unknown");
    const tokenHash = purchaseToken ? await sha256Hex(purchaseToken) : null;

    await adminClient.from("rtdn_events").insert({
      message_id: messageId,
      token_hash: tokenHash,
      event_type: notifType,
    });

    if (purchaseToken && tokenHash) {
      const packageName = requireEnv("ANDROID_PACKAGE_NAME");
      const googleAccessToken = requireEnv("GOOGLE_PLAY_ACCESS_TOKEN");
      const apiUrl =
        `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(packageName)}` +
        `/purchases/subscriptionsv2/tokens/${encodeURIComponent(purchaseToken)}`;
      const gRes = await fetch(apiUrl, {
        headers: { Authorization: `Bearer ${googleAccessToken}` },
      });
      if (gRes.ok) {
        const sub = (await gRes.json()) as Record<string, unknown>;
        const state = typeof sub.subscriptionState === "string" ? sub.subscriptionState : "";
        const active = state === "SUBSCRIPTION_STATE_ACTIVE" ||
          state === "SUBSCRIPTION_STATE_IN_GRACE_PERIOD";
        const lineItems = Array.isArray(sub.lineItems) ? sub.lineItems as Record<string, unknown>[] : [];
        const expiresAt = typeof lineItems[0]?.expiryTime === "string" ? lineItems[0].expiryTime : null;

        const { data: purchase } = await adminClient
          .from("purchases")
          .update({ state: active ? "active" : "expired", updated_at: new Date().toISOString() })
          .eq("token_hash", tokenHash)
          .select("user_id")
          .maybeSingle();

        if (purchase?.user_id) {
          await adminClient.from("entitlements").upsert({
            user_id: purchase.user_id,
            plan: active ? "pro" : "free",
            status: active ? "active" : "expired",
            expires_at: expiresAt,
            updated_at: new Date().toISOString(),
          }, { onConflict: "user_id" });
        }
      }
    }

    return jsonResponse({ ok: true });
  } catch (e) {
    const msg = e instanceof Error ? e.message : "ERROR";
    const status = msg.includes("OIDC") ? 401 : 400;
    return errorResponse(msg, status);
  }
});
