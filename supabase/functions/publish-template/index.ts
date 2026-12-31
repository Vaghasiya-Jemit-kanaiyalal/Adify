import { requireAdminMfa, requireAuth } from "../_shared/auth.ts";
import { errorResponse, jsonResponse, readBoundedJson } from "../_shared/http.ts";
import { validateTemplateSchema } from "../_shared/template_validator.ts";

const ALLOWED_FORMATS = new Set(["visiting_card", "poster_a4", "social_story", "menu_card"]);

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") return errorResponse("METHOD_NOT_ALLOWED", 405);
  try {
    const auth = await requireAuth(req);
    // Strict server-only admin_users lookup + MFA aal2 (NEVER user_metadata, S-04)
    await requireAdminMfa(auth);

    const body = (await readBoundedJson(req, 65536)) as Record<string, unknown>;
    const templateId = typeof body.templateId === "string" ? body.templateId.trim() : "";
    const category = typeof body.category === "string" ? body.category.trim() : "fast_food";
    const format = typeof body.format === "string" ? body.format.trim() : "";
    const version = typeof body.version === "number" ? body.version : 0;
    const isPremium = Boolean(body.isPremium);
    const thumbPath = typeof body.thumbPath === "string" ? body.thumbPath.trim() : "";
    const schema = body.schema;

    if (!templateId || templateId.length > 80 || !ALLOWED_FORMATS.has(format) || !Number.isInteger(version) || version < 1) {
      return errorResponse("INVALID_TEMPLATE_METADATA", 400);
    }

    // Enforce identical S-13 bounds & allowlists server-side
    validateTemplateSchema(schema);

    // Ensure template metadata row exists without prematurely bumping latest_version
    const { data: existingTpl } = await auth.adminClient
      .from("templates")
      .select("id, latest_version")
      .eq("id", templateId)
      .maybeSingle();

    if (!existingTpl) {
      const { error: tplErr } = await auth.adminClient.from("templates").insert({
        id: templateId,
        category,
        format,
        latest_version: version,
        thumb_path: thumbPath,
        is_premium: isPremium,
        status: "draft",
      });
      if (tplErr) return errorResponse("TEMPLATE_CREATE_FAILED", 500);
    }

    // Insert new immutable published version row first (DB trigger blocks overwriting, S-15)
    const { error: verErr } = await auth.adminClient.from("template_versions").insert({
      template_id: templateId,
      version,
      schema,
      schema_version: 1,
      status: "published",
      published_at: new Date().toISOString(),
    });
    if (verErr) return errorResponse("VERSION_ALREADY_PUBLISHED", 409);

    // Only publish / advance latest_version after immutable version insert succeeds
    await auth.adminClient
      .from("templates")
      .update({
        category,
        format,
        latest_version: Math.max(existingTpl?.latest_version ?? 1, version),
        thumb_path: thumbPath,
        is_premium: isPremium,
        status: "published",
      })
      .eq("id", templateId);

    await auth.adminClient.from("admin_audit_logs").insert({
      actor_id: auth.id,
      action: "publish_template",
      target_type: "template_version",
      target_id: `${templateId}@${version}`,
      diff_summary: { format, isPremium },
    });

    return jsonResponse({ templateId, version, status: "published" }, 201);
  } catch (e) {
    const msg = e instanceof Error ? e.message : "ERROR";
    const status = msg === "UNAUTHENTICATED" ? 401 : (msg === "MFA_REQUIRED" || msg === "FORBIDDEN_ADMIN" ? 403 : 400);
    return errorResponse(msg, status);
  }
});
