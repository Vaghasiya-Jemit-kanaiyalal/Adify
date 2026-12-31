import { requireAuth } from "../_shared/auth.ts";
import { errorResponse, jsonResponse, readBoundedJson } from "../_shared/http.ts";

const MIME_TO_EXT: Record<string, string> = {
  "image/jpeg": "jpg",
  "image/png": "png",
  "image/webp": "webp",
};
const MAX_UPLOAD_BYTES = 10 * 1024 * 1024;

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") return errorResponse("METHOD_NOT_ALLOWED", 405);
  try {
    const auth = await requireAuth(req);
    const body = (await readBoundedJson(req, 4096)) as Record<string, unknown>;
    const mimeType = typeof body.mimeType === "string" ? body.mimeType : "";
    const bytes = typeof body.bytes === "number" ? body.bytes : 0;

    // Strict allowlist (NO SVG uploads, S-08)
    const ext = MIME_TO_EXT[mimeType];
    if (!ext) return errorResponse("UNSUPPORTED_MIME", 400);
    if (!Number.isInteger(bytes) || bytes <= 0 || bytes > MAX_UPLOAD_BYTES) {
      return errorResponse("INVALID_FILE_SIZE", 400);
    }

    // Server-generated path strictly scoped to {uid}/{uuid}.{ext} (ignores client filename)
    const assetId = crypto.randomUUID();
    const rawPath = `${auth.id}/${assetId}.${ext}`;

    const { error: dbErr } = await auth.adminClient.from("user_assets").insert({
      id: assetId,
      owner_id: auth.id,
      storage_path: rawPath,
      mime_type: mimeType,
      bytes,
      status: "pending",
    });
    if (dbErr) return errorResponse("ASSET_RECORD_FAILED", 500);

    const { data: signed, error: signErr } = await auth.adminClient.storage
      .from("user-photos")
      .createSignedUploadUrl(rawPath, { upsert: false });
    if (signErr || !signed) return errorResponse("SIGNED_URL_FAILED", 500);

    return jsonResponse({
      assetId,
      storagePath: rawPath,
      uploadUrl: signed.signedUrl,
      token: signed.token,
    });
  } catch (e) {
    const msg = e instanceof Error ? e.message : "ERROR";
    return errorResponse(msg === "UNAUTHENTICATED" ? msg : "BAD_REQUEST", msg === "UNAUTHENTICATED" ? 401 : 400);
  }
});
