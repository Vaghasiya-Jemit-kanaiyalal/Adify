import { createClient } from "jsr:@supabase/supabase-js@2";
import { errorResponse, readBoundedJson, requireEnv, securityHeaders } from "../_shared/http.ts";

const ALLOWED_KINDS = new Set(["feedback", "pro_interest"]);
const ALLOWED_CATEGORIES = new Set([
  "general",
  "bug",
  "feature",
  "template",
  "pro_interest",
]);
const ALLOWED_LANGS = new Set(["en", "hi", "gu"]);
const MAX_BODY_BYTES = 4096;
const MAX_MESSAGE_LEN = 500;
const MAX_CONTACT_LEN = 100;
const MAX_AUTH_SUBMISSIONS_PER_HOUR = 10;
const MAX_IP_SUBMISSIONS_PER_HOUR = 5;
const MAX_IP_SUBMISSIONS_PER_DAY = 12;
const MAX_GLOBAL_GUEST_PER_HOUR = 200;
const DEDUPE_WINDOW_MS = 10 * 60 * 1000; // 10 minutes

async function sha256Hex(input: string): Promise<string> {
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(input),
  );
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function extractClientIp(req: Request): string {
  const cfIp = req.headers.get("cf-connecting-ip")?.trim();
  if (cfIp && cfIp.length > 0 && cfIp.length <= 64) {
    return cfIp;
  }
  const forwarded = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim();
  if (forwarded && forwarded.length > 0 && forwarded.length <= 64) {
    return forwarded;
  }
  return "unknown";
}

const corsHeaders: Record<string, string> = {
  ...securityHeaders,
  "access-control-allow-origin": Deno.env.get("ALLOWED_ORIGIN") ?? "*",
  "access-control-allow-methods": "POST, OPTIONS",
  "access-control-allow-headers":
    "authorization, x-client-info, apikey, content-type, x-supabase-api-version",
};

function respond(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders,
  });
}

function cleanText(raw: unknown, maxLen: number): string {
  if (typeof raw !== "string") {
    return "";
  }
  // Strip ASCII control characters (except newline/tab) and bound length.
  return raw
    .replace(/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/g, "")
    .trim()
    .slice(0, maxLen);
}

async function notifyOwnerIfConfigured(entry: {
  kind: string;
  category: string;
  message: string;
  contact: string | null;
  appLanguage: string;
}): Promise<void> {
  const tgToken = Deno.env.get("OWNER_TELEGRAM_BOT_TOKEN")?.trim();
  const tgChatId = Deno.env.get("OWNER_TELEGRAM_CHAT_ID")?.trim();
  const resendKey = Deno.env.get("RESEND_API_KEY")?.trim();
  const ownerEmail = Deno.env.get("OWNER_EMAIL")?.trim();
  const fromEmail =
    Deno.env.get("FEEDBACK_FROM_EMAIL")?.trim() ?? "onboarding@resend.dev";

  const label =
    entry.kind === "pro_interest"
      ? "GO Poster Pro Interest (₹30/mo)"
      : `Feedback (${entry.category})`;
  const textBody = [
    `[${label}]`,
    `Language: ${entry.appLanguage.toUpperCase()}`,
    `Message: ${entry.message}`,
    entry.contact ? `Contact: ${entry.contact}` : "Contact: (not provided)",
  ].join("\n");

  const tasks: Promise<unknown>[] = [];

  if (tgToken && tgChatId) {
    tasks.push(
      fetch(`https://api.telegram.org/bot${tgToken}/sendMessage`, {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          chat_id: tgChatId,
          text: textBody,
        }),
        signal: AbortSignal.timeout(4000),
      }).catch(() => undefined),
    );
  }

  if (resendKey && ownerEmail) {
    tasks.push(
      fetch("https://api.resend.com/emails", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${resendKey}`,
          "content-type": "application/json",
        },
        body: JSON.stringify({
          from: fromEmail,
          to: [ownerEmail],
          subject: `GO Poster: ${label}`,
          text: textBody,
        }),
        signal: AbortSignal.timeout(4000),
      }).catch(() => undefined),
    );
  }

  if (tasks.length > 0) {
    await Promise.allSettled(tasks);
  }
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return errorResponse("METHOD_NOT_ALLOWED", 405);
  }

  try {
    const raw = await readBoundedJson(req, MAX_BODY_BYTES);
    if (!raw || typeof raw !== "object" || Array.isArray(raw)) {
      return respond({ error: "INVALID_INPUT" }, 400);
    }
    const body = raw as Record<string, unknown>;

    const kind = typeof body.kind === "string" ? body.kind.trim() : "";
    const category =
      typeof body.category === "string" ? body.category.trim() : "general";
    const message = cleanText(body.message, MAX_MESSAGE_LEN);
    const contactRaw = cleanText(body.contact, MAX_CONTACT_LEN);
    const contact = contactRaw.length > 0 ? contactRaw : null;
    const appLanguage =
      typeof body.appLanguage === "string" && ALLOWED_LANGS.has(body.appLanguage)
        ? body.appLanguage
        : "en";

    if (!ALLOWED_KINDS.has(kind) || !ALLOWED_CATEGORIES.has(category)) {
      return respond({ error: "INVALID_CATEGORY" }, 400);
    }
    if (message.length < 1) {
      return respond({ error: "MESSAGE_REQUIRED" }, 400);
    }

    const supabaseUrl = requireEnv("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")?.trim();
    const serviceKey = requireEnv("SUPABASE_SERVICE_ROLE_KEY");

    const adminClient = createClient(supabaseUrl, serviceKey, {
      auth: { persistSession: false },
    });

    // Derive user_id ONLY from a verified Bearer JWT (never trust body user_id).
    // Skip non-JWT publishable keys (`sb_publishable_...`) cleanly for guests.
    let verifiedUserId: string | null = null;
    const authHeader = req.headers.get("authorization") ?? "";
    if (anonKey && authHeader.startsWith("Bearer ")) {
      const jwt = authHeader.slice(7).trim();
      if (jwt.split(".").length === 3) {
        try {
          const userClient = createClient(supabaseUrl, anonKey, {
            global: { headers: { Authorization: `Bearer ${jwt}` } },
            auth: { persistSession: false },
          });
          const { data } = await userClient.auth.getUser(jwt);
          if (data.user) {
            verifiedUserId = data.user.id;
          }
        } catch {
          verifiedUserId = null;
        }
      }
    }

    // Privacy-preserving keyed hashes (raw IP is NEVER stored or logged).
    const salt =
      Deno.env.get("IP_HASH_SALT")?.trim() ||
      (await sha256Hex(`goposter_feedback_salt:${serviceKey}`));
    const clientIp = extractClientIp(req);
    const ipHash = await sha256Hex(`${salt}:ip:${clientIp}`);
    const dedupeHash = await sha256Hex(
      `${salt}:dedupe:${ipHash}:${kind}:${message.toLowerCase()}`,
    );

    const nowMs = Date.now();
    const oneHourAgo = new Date(nowMs - 3600_000).toISOString();
    const oneDayAgo = new Date(nowMs - 24 * 3600_000).toISOString();
    const dedupeSince = new Date(nowMs - DEDUPE_WINDOW_MS).toISOString();

    // 1. Silent duplicate guard (same IP + kind + message within 10 min).
    const { count: dupCount } = await adminClient
      .from("feedback_submissions")
      .select("id", { count: "exact", head: true })
      .eq("dedupe_hash", dedupeHash)
      .gte("created_at", dedupeSince);
    if ((dupCount ?? 0) > 0) {
      return respond({ ok: true, deduped: true }, 200);
    }

    // 2. Per-user rate limit when signed in.
    if (verifiedUserId) {
      const { count } = await adminClient
        .from("feedback_submissions")
        .select("id", { count: "exact", head: true })
        .eq("user_id", verifiedUserId)
        .gte("created_at", oneHourAgo);
      if ((count ?? 0) >= MAX_AUTH_SUBMISSIONS_PER_HOUR) {
        return respond({ error: "RATE_LIMITED" }, 429);
      }
    } else {
      // 3. Per-IP-hash guest limits (hourly + daily) + global circuit breaker.
      const [ipHourRes, ipDayRes, globalHourRes] = await Promise.all([
        adminClient
          .from("feedback_submissions")
          .select("id", { count: "exact", head: true })
          .eq("ip_hash", ipHash)
          .gte("created_at", oneHourAgo),
        adminClient
          .from("feedback_submissions")
          .select("id", { count: "exact", head: true })
          .eq("ip_hash", ipHash)
          .gte("created_at", oneDayAgo),
        adminClient
          .from("feedback_submissions")
          .select("id", { count: "exact", head: true })
          .is("user_id", null)
          .gte("created_at", oneHourAgo),
      ]);
      if (
        (ipHourRes.count ?? 0) >= MAX_IP_SUBMISSIONS_PER_HOUR ||
        (ipDayRes.count ?? 0) >= MAX_IP_SUBMISSIONS_PER_DAY ||
        (globalHourRes.count ?? 0) >= MAX_GLOBAL_GUEST_PER_HOUR
      ) {
        return respond({ error: "RATE_LIMITED" }, 429);
      }
    }

    const { error: insertErr } = await adminClient
      .from("feedback_submissions")
      .insert({
        user_id: verifiedUserId,
        kind,
        category: kind === "pro_interest" ? "pro_interest" : category,
        message,
        contact,
        app_language: appLanguage,
        ip_hash: ipHash,
        dedupe_hash: dedupeHash,
      });
    if (insertErr) {
      // Log error code only (never log message, contact, or tokens).
      console.error("feedback_insert_failed", insertErr.code ?? "unknown");
      return respond({ error: "SAVE_FAILED" }, 500);
    }

    await notifyOwnerIfConfigured({
      kind,
      category: kind === "pro_interest" ? "pro_interest" : category,
      message,
      contact,
      appLanguage,
    });

    return respond({ ok: true }, 200);
  } catch (err) {
    if (err instanceof Error && err.message === "PAYLOAD_TOO_LARGE") {
      return respond({ error: "PAYLOAD_TOO_LARGE" }, 413);
    }
    return respond({ error: "REQUEST_FAILED" }, 400);
  }
});
