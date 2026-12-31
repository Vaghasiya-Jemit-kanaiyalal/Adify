import { requireAuth } from "../_shared/auth.ts";
import { errorResponse, jsonResponse } from "../_shared/http.ts";

const MAX_AUTH_AGE_SECONDS = 600; // Require re-auth within 10 minutes before erasure (S-12)

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") return errorResponse("METHOD_NOT_ALLOWED", 405);
  try {
    const auth = await requireAuth(req);
    const nowSec = Math.floor(Date.now() / 1000);
    if (auth.iat <= 0 || nowSec - auth.iat > MAX_AUTH_AGE_SECONDS) {
      return errorResponse("REAUTH_REQUIRED", 403);
    }

    const { data: job } = await auth.adminClient
      .from("deletion_jobs")
      .insert({ user_id: auth.id, status: "in_progress", step: "storage_cleanup" })
      .select("id")
      .single();

    // 1. Delete user's private storage objects under {uid}/ prefix
    const { data: files } = await auth.adminClient.storage
      .from("user-photos")
      .list(auth.id, { limit: 1000 });
    if (files && files.length > 0) {
      const paths = files.map((f) => `${auth.id}/${f.name}`);
      await auth.adminClient.storage.from("user-photos").remove(paths);
    }

    // 2. Unlink purchases while retaining non-reversible token_hash/order_id for anti-fraud & tax records (S-12)
    await auth.adminClient
      .from("purchases")
      .update({ user_id: null })
      .eq("user_id", auth.id);

    // 3. Delete PII rows (cascade also covers profiles/businesses/designs/user_assets/consents/entitlements)
    await auth.adminClient.from("designs").delete().eq("user_id", auth.id);
    await auth.adminClient.from("businesses").delete().eq("user_id", auth.id);
    await auth.adminClient.from("user_assets").delete().eq("owner_id", auth.id);
    await auth.adminClient.from("consents").delete().eq("user_id", auth.id);
    await auth.adminClient.from("profiles").delete().eq("id", auth.id);

    // 4. Delete Auth user account
    const { error: delErr } = await auth.adminClient.auth.admin.deleteUser(auth.id);
    if (delErr) {
      if (job?.id) {
        await auth.adminClient
          .from("deletion_jobs")
          .update({ status: "failed", step: "auth_delete", error_code: "AUTH_DELETE_FAILED" })
          .eq("id", job.id);
      }
      return errorResponse("ACCOUNT_DELETE_INCOMPLETE", 500);
    }

    if (job?.id) {
      await auth.adminClient
        .from("deletion_jobs")
        .update({ status: "completed", step: "done", completed_at: new Date().toISOString() })
        .eq("id", job.id);
    }

    return jsonResponse({
      deleted: true,
      note: "Active Google Play subscriptions must be cancelled in Google Play Store.",
    });
  } catch (e) {
    const msg = e instanceof Error ? e.message : "ERROR";
    return errorResponse(msg === "UNAUTHENTICATED" ? msg : "DELETE_ERROR", msg === "UNAUTHENTICATED" ? 401 : 500);
  }
});
