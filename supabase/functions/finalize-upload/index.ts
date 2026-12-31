import { requireAuth } from "../_shared/auth.ts";
import { errorResponse, jsonResponse, readBoundedJson } from "../_shared/http.ts";
import { inspectAndStripImage } from "../_shared/image_check.ts";

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") return errorResponse("METHOD_NOT_ALLOWED", 405);
  try {
    const auth = await requireAuth(req);
    const body = (await readBoundedJson(req, 4096)) as Record<string, unknown>;
    const assetId = typeof body.assetId === "string" ? body.assetId.trim() : "";
    if (!assetId) return errorResponse("MISSING_ASSET_ID", 400);

    const { data: asset, error: fetchErr } = await auth.adminClient
      .from("user_assets")
      .select("id, owner_id, storage_path, status")
      .eq("id", assetId)
      .eq("owner_id", auth.id)
      .maybeSingle();
    if (fetchErr || !asset) return errorResponse("ASSET_NOT_FOUND", 404);
    if (asset.status === "ready") return jsonResponse({ assetId, status: "ready" });

    const { data: blob, error: dlErr } = await auth.adminClient.storage
      .from("user-photos")
      .download(asset.storage_path);
    if (dlErr || !blob) return errorResponse("UPLOAD_NOT_FOUND", 404);

    const rawBytes = new Uint8Array(await blob.arrayBuffer());
    let inspected;
    try {
      inspected = inspectAndStripImage(rawBytes);
    } catch (e) {
      await auth.adminClient.storage.from("user-photos").remove([asset.storage_path]);
      await auth.adminClient.from("user_assets").update({ status: "rejected" }).eq("id", assetId);
      const code = e instanceof Error ? e.message : "INVALID_IMAGE";
      return errorResponse(code, 400);
    }

    // Overwrite stored object with metadata-stripped clean bytes (EXIF/GPS/XMP removed, S-08)
    const { error: upErr } = await auth.adminClient.storage
      .from("user-photos")
      .upload(asset.storage_path, inspected.strippedBytes, {
        contentType: inspected.mimeType,
        upsert: true,
      });
    if (upErr) return errorResponse("STORE_CLEAN_FAILED", 500);

    const { error: updErr } = await auth.adminClient
      .from("user_assets")
      .update({
        mime_type: inspected.mimeType,
        bytes: inspected.strippedBytes.byteLength,
        width: inspected.width,
        height: inspected.height,
        status: "ready",
      })
      .eq("id", assetId)
      .eq("owner_id", auth.id);
    if (updErr) return errorResponse("FINALIZE_FAILED", 500);

    return jsonResponse({
      assetId,
      status: "ready",
      width: inspected.width,
      height: inspected.height,
      bytes: inspected.strippedBytes.byteLength,
    });
  } catch (e) {
    const msg = e instanceof Error ? e.message : "ERROR";
    return errorResponse(msg === "UNAUTHENTICATED" ? msg : "BAD_REQUEST", msg === "UNAUTHENTICATED" ? 401 : 400);
  }
});
