import { createClient, type SupabaseClient } from "jsr:@supabase/supabase-js@2";
import { requireEnv } from "./http.ts";

export interface AuthenticatedUser {
  id: string;
  aal: string;
  iat: number;
  client: SupabaseClient;
  adminClient: SupabaseClient;
}

function decodeJwtPayload(token: string): Record<string, unknown> {
  const parts = token.split(".");
  if (parts.length !== 3) {
    throw new Error("INVALID_JWT");
  }
  const b64 = parts[1].replace(/-/g, "+").replace(/_/g, "/");
  const padded = b64 + "=".repeat((4 - (b64.length % 4)) % 4);
  const raw = atob(padded);
  return JSON.parse(raw) as Record<string, unknown>;
}

/** Authenticates caller JWT strictly against Supabase Auth (never trusts body user_id). */
export async function requireAuth(req: Request): Promise<AuthenticatedUser> {
  const header = req.headers.get("authorization") ?? "";
  if (!header.startsWith("Bearer ")) {
    throw new Error("UNAUTHENTICATED");
  }
  const jwt = header.slice(7).trim();
  const url = requireEnv("SUPABASE_URL");
  const anonKey = requireEnv("SUPABASE_ANON_KEY");
  const serviceKey = requireEnv("SUPABASE_SERVICE_ROLE_KEY");

  const userClient = createClient(url, anonKey, {
    global: { headers: { Authorization: `Bearer ${jwt}` } },
    auth: { persistSession: false },
  });
  const { data, error } = await userClient.auth.getUser(jwt);
  if (error || !data.user) {
    throw new Error("UNAUTHENTICATED");
  }

  const payload = decodeJwtPayload(jwt);
  const aal = typeof payload.aal === "string" ? payload.aal : "aal1";
  const iat = typeof payload.iat === "number" ? payload.iat : 0;

  const adminClient = createClient(url, serviceKey, {
    auth: { persistSession: false },
  });

  return { id: data.user.id, aal, iat, client: userClient, adminClient };
}

/** Checks server-only `admin_users` table (NEVER `user_metadata`) + MFA `aal2` (`S-04`). */
export async function requireAdminMfa(auth: AuthenticatedUser): Promise<string> {
  if (auth.aal !== "aal2") {
    throw new Error("MFA_REQUIRED");
  }
  const { data, error } = await auth.adminClient
    .from("admin_users")
    .select("role")
    .eq("user_id", auth.id)
    .maybeSingle();
  if (error || !data || (data.role !== "admin" && data.role !== "publisher")) {
    throw new Error("FORBIDDEN_ADMIN");
  }
  return data.role as string;
}

export async function sha256Hex(input: string): Promise<string> {
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(input),
  );
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}
