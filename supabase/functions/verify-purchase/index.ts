import { requireAuth, sha256Hex } from "../_shared/auth.ts";
import { errorResponse, jsonResponse, readBoundedJson, requireEnv } from "../_shared/http.ts";

const ALLOWED_PRODUCTS = new Set(["postermint_pro_monthly", "postermint_pro_yearly"]);

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") return errorResponse("METHOD_NOT_ALLOWED", 405);
  try {
    const auth = await requireAuth(req);
    const body = (await readBoundedJson(req, 4096)) as Record<string, unknown>;
    const productId = typeof body.productId === "string" ? body.productId.trim() : "";
    const purchaseToken = typeof body.purchaseToken === "string" ? body.purchaseToken.trim() : "";

    if (!ALLOWED_PRODUCTS.has(productId) || purchaseToken.length < 16) {
      return errorResponse("INVALID_PURCHASE_INPUT", 400);
    }

    const packageName = requireEnv("ANDROID_PACKAGE_NAME");
    const appEnv = requireEnv("APP_ENV"); // "production" or "staging"
    const googleAccessToken = requireEnv("GOOGLE_PLAY_ACCESS_TOKEN");
    const tokenHash = await sha256Hex(purchaseToken);
    const expectedAccountId = await sha256Hex(`postermint:${auth.id}`);

    // Replay guard: reject if token_hash already belongs to another account (S-01)
    const { data: existing } = await auth.adminClient
      .from("purchases")
      .select("user_id")
      .eq("token_hash", tokenHash)
      .maybeSingle();
    if (existing && existing.user_id !== auth.id) {
      return errorResponse("TOKEN_ALREADY_CLAIMED", 409);
    }

    // Verify subscription directly with Google Play Developer API
    const apiUrl =
      `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(packageName)}` +
      `/purchases/subscriptionsv2/tokens/${encodeURIComponent(purchaseToken)}`;
    const googleRes = await fetch(apiUrl, {
      headers: { Authorization: `Bearer ${googleAccessToken}` },
    });
    if (!googleRes.ok) {
      return errorResponse("GOOGLE_VERIFY_FAILED", 402);
    }
    const sub = (await googleRes.json()) as Record<string, unknown>;

    // Block sandbox/test purchases in production (S-01)
    const isTest = Boolean(sub.testPurchase);
    if (appEnv === "production" && isTest) {
      return errorResponse("SANDBOX_TOKEN_REJECTED", 403);
    }

    // Verify account binding prevents token sharing across accounts
    const externalIds = sub.externalAccountIdentifiers as Record<string, unknown> | undefined;
    const obfuscatedId = typeof externalIds?.obfuscatedExternalAccountId === "string"
      ? externalIds.obfuscatedExternalAccountId
      : "";
    if (obfuscatedId && obfuscatedId !== expectedAccountId) {
      return errorResponse("ACCOUNT_BINDING_MISMATCH", 403);
    }

    const subState = typeof sub.subscriptionState === "string" ? sub.subscriptionState : "";
    const active = subState === "SUBSCRIPTION_STATE_ACTIVE" ||
      subState === "SUBSCRIPTION_STATE_IN_GRACE_PERIOD";
    const orderId = typeof sub.latestOrderId === "string" ? sub.latestOrderId : tokenHash;
    const lineItems = Array.isArray(sub.lineItems) ? sub.lineItems as Record<string, unknown>[] : [];
    const expiresAt = typeof lineItems[0]?.expiryTime === "string" ? lineItems[0].expiryTime : null;

    // Server-side acknowledge to prevent Google's 3-day auto-refund
    let acknowledgedAt: string | null = null;
    if (active && sub.acknowledgementState !== "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED") {
      const ackUrl =
        `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(packageName)}` +
        `/purchases/subscriptions/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(purchaseToken)}:acknowledge`;
      const ackRes = await fetch(ackUrl, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${googleAccessToken}`,
          "content-type": "application/json",
        },
        body: "{}",
      });
      if (ackRes.ok) acknowledgedAt = new Date().toISOString();
    }

    if (existing) {
      if (existing.user_id !== auth.id) {
        return errorResponse("TOKEN_ALREADY_CLAIMED", 409);
      }
      const { error: updErr } = await auth.adminClient
        .from("purchases")
        .update({
          state: active ? "active" : "expired",
          environment: isTest ? "sandbox" : "production",
          acknowledged_at: acknowledgedAt ?? undefined,
          updated_at: new Date().toISOString(),
        })
        .eq("token_hash", tokenHash)
        .eq("user_id", auth.id);
      if (updErr) return errorResponse("PURCHASE_UPDATE_FAILED", 500);
    } else {
      const { error: insErr } = await auth.adminClient.from("purchases").insert({
        user_id: auth.id,
        product_id: productId,
        token_hash: tokenHash,
        order_id: orderId,
        // Production deployment should encrypt via Vault/KMS before insert
        encrypted_token: `sha256:${tokenHash}`,
        state: active ? "active" : "expired",
        environment: isTest ? "sandbox" : "production",
        acknowledged_at: acknowledgedAt,
        updated_at: new Date().toISOString(),
      });
      // Catch race-condition unique violation (23505) on token_hash or order_id
      if (insErr) return errorResponse("TOKEN_ALREADY_CLAIMED", 409);
    }

    await auth.adminClient.from("entitlements").upsert({
      user_id: auth.id,
      plan: active ? "pro" : "free",
      status: active ? "active" : "expired",
      expires_at: expiresAt,
      source_env: isTest ? "sandbox" : "production",
      updated_at: new Date().toISOString(),
    }, { onConflict: "user_id" });

    return jsonResponse({
      plan: active ? "pro" : "free",
      status: active ? "active" : "expired",
      expiresAt,
      acknowledged: Boolean(acknowledgedAt),
    });
  } catch (e) {
    const msg = e instanceof Error ? e.message : "ERROR";
    return errorResponse(msg === "UNAUTHENTICATED" ? msg : "PURCHASE_ERROR", msg === "UNAUTHENTICATED" ? 401 : 400);
  }
});
