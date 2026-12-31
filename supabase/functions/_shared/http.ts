export const securityHeaders: Record<string, string> = {
  "content-type": "application/json; charset=utf-8",
  "x-content-type-options": "nosniff",
  "cache-control": "no-store",
};

export function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: securityHeaders,
  });
}

export function errorResponse(code: string, status: number): Response {
  // Never emit raw stack traces, SQL errors, tokens, or PII to clients.
  return jsonResponse({ error: code }, status);
}

export async function readBoundedJson(
  req: Request,
  maxBytes = 65536,
): Promise<unknown> {
  const lenHeader = req.headers.get("content-length");
  if (lenHeader && Number(lenHeader) > maxBytes) {
    throw new Error("PAYLOAD_TOO_LARGE");
  }
  const buf = new Uint8Array(await req.arrayBuffer());
  if (buf.byteLength > maxBytes) {
    throw new Error("PAYLOAD_TOO_LARGE");
  }
  const text = new TextDecoder("utf-8", { fatal: true }).decode(buf);
  return JSON.parse(text);
}

export function requireEnv(name: string): string {
  const value = Deno.env.get(name);
  if (!value || value.trim().length === 0) {
    throw new Error(`MISSING_ENV_${name}`);
  }
  return value.trim();
}
