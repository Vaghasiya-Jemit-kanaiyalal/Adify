// Server-side twin of packages/renderer/lib/src/schema/template_validator.dart (S-04, S-13).

const ALLOWED_FONTS = new Set([
  "Baloo",
  "NotoSans",
  "NotoSansDevanagari",
  "NotoSansGujarati",
]);
const ALLOWED_IMAGE_BINDS = new Set(["photo", "secondaryPhoto", "business.logo"]);
const ALLOWED_TEXT_BINDS = new Set([
  "business.name",
  "business.tagline",
  "business.phone",
  "business.address",
  "business.hours",
  "offer.headline",
  "offer.subtext",
  "offer.price",
  "offer.code",
  "menu.item1",
  "menu.item2",
  "menu.item3",
  "cta.label",
]);
const ALLOWED_TOKENS = new Set([
  "$primary",
  "$primaryText",
  "$accent",
  "$accentText",
  "$text",
  "$background",
  "$backgroundText",
]);
const FORBIDDEN_KEYS = new Set(["__proto__", "constructor", "prototype"]);
const HEX_RE = /^#[0-9A-Fa-f]{6}$/;

function isObj(v: unknown): v is Record<string, unknown> {
  return typeof v === "object" && v !== null && !Array.isArray(v);
}

function checkDepth(node: unknown, depth: number): void {
  if (depth > 8) throw new Error("MAX_DEPTH_EXCEEDED");
  if (Array.isArray(node)) {
    for (const item of node) checkDepth(item, depth + 1);
  } else if (isObj(node)) {
    for (const [k, v] of Object.entries(node)) {
      if (FORBIDDEN_KEYS.has(k)) throw new Error("FORBIDDEN_KEY");
      checkDepth(v, depth + 1);
    }
  }
}

function checkFinite(v: unknown, code: string): number {
  if (typeof v !== "number" || !Number.isFinite(v)) throw new Error(code);
  return v;
}

function checkBox(raw: unknown): void {
  if (!Array.isArray(raw) || raw.length !== 4) throw new Error("INVALID_BOX");
  const [x, y, w, h] = raw.map((n) => checkFinite(n, "INVALID_BOX"));
  if (x < -0.2 || x > 1.2 || y < -0.2 || y > 1.2 || w <= 0 || w > 1.4 || h <= 0 || h > 1.4) {
    throw new Error("BOX_OUT_OF_RANGE");
  }
}

function checkColorOrToken(raw: unknown): void {
  if (typeof raw !== "string") throw new Error("INVALID_COLOR");
  if (!ALLOWED_TOKENS.has(raw) && !HEX_RE.test(raw)) throw new Error("INVALID_COLOR");
}

export function validateTemplateSchema(raw: unknown): void {
  const bytes = new TextEncoder().encode(JSON.stringify(raw)).byteLength;
  if (bytes > 65536) throw new Error("TEMPLATE_TOO_LARGE");

  checkDepth(raw, 1);
  if (!isObj(raw)) throw new Error("INVALID_ROOT");
  if (raw.schemaVersion !== 1) throw new Error("UNSUPPORTED_SCHEMA_VERSION");

  if (!isObj(raw.size)) throw new Error("INVALID_SIZE");
  const unit = raw.size.unit;
  if (unit !== "mm" && unit !== "px") throw new Error("INVALID_UNIT");
  const w = checkFinite(raw.size.w, "INVALID_SIZE");
  const h = checkFinite(raw.size.h, "INVALID_SIZE");
  const bleed = checkFinite(raw.size.bleed, "INVALID_SIZE");
  const maxDim = unit === "mm" ? 1000 : 4096;
  const maxBleed = unit === "mm" ? 10 : 200;
  if (w <= 0 || w > maxDim || h <= 0 || h > maxDim || bleed < 0 || bleed > maxBleed) {
    throw new Error("DIMENSION_OUT_OF_RANGE");
  }

  const pxW = unit === "px" ? w + bleed * 2 : ((w + bleed * 2) / 25.4) * 300;
  const pxH = unit === "px" ? h + bleed * 2 : ((h + bleed * 2) / 25.4) * 300;
  if (pxW * pxH > 16777216) throw new Error("PIXEL_CAP_EXCEEDED");

  if (!isObj(raw.colors)) throw new Error("INVALID_COLORS");
  for (const key of ["primary", "accent", "text"]) {
    const val = raw.colors[key];
    if (typeof val !== "string" || !HEX_RE.test(val)) throw new Error("INVALID_COLOR");
  }
  if ("background" in raw.colors) {
    const val = raw.colors.background;
    if (typeof val !== "string" || !HEX_RE.test(val)) throw new Error("INVALID_COLOR");
  }

  if (!Array.isArray(raw.layers) || raw.layers.length < 1 || raw.layers.length > 64) {
    throw new Error("INVALID_LAYER_COUNT");
  }

  for (const layer of raw.layers) {
    if (!isObj(layer)) throw new Error("INVALID_LAYER");
    checkBox(layer.box);
    if (layer.type === "rect") {
      checkColorOrToken(layer.fill);
      if ("cornerRadius" in layer) {
        const r = checkFinite(layer.cornerRadius, "INVALID_CORNER_RADIUS");
        if (r < 0 || r > 0.5) throw new Error("INVALID_CORNER_RADIUS");
      }
    } else if (layer.type === "image") {
      if (typeof layer.bind !== "string" || !ALLOWED_IMAGE_BINDS.has(layer.bind)) {
        throw new Error("INVALID_IMAGE_BIND");
      }
      if (layer.fit !== "cover" && layer.fit !== "contain") {
        throw new Error("INVALID_FIT");
      }
    } else if (layer.type === "text") {
      if (typeof layer.bind !== "string" || !ALLOWED_TEXT_BINDS.has(layer.bind)) {
        throw new Error("INVALID_TEXT_BIND");
      }
      checkColorOrToken(layer.color);
      if (typeof layer.font !== "string" || !ALLOWED_FONTS.has(layer.font)) {
        throw new Error("INVALID_FONT");
      }
      if (typeof layer.maxLines !== "number" || !Number.isInteger(layer.maxLines) || layer.maxLines < 1 || layer.maxLines > 12) {
        throw new Error("INVALID_MAX_LINES");
      }
      if (typeof layer.autoFit !== "boolean") throw new Error("INVALID_AUTOFIT");
    } else {
      throw new Error("INVALID_LAYER_TYPE");
    }
  }
}
