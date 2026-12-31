// Magic-byte verification, dimension check (anti-image-bomb), and JPEG EXIF/GPS metadata stripping (S-08).

export interface ImageInspection {
  mimeType: "image/jpeg" | "image/png" | "image/webp";
  width: number;
  height: number;
  strippedBytes: Uint8Array;
}

const MAX_DIM = 4096;

export function detectMime(bytes: Uint8Array): "image/jpeg" | "image/png" | "image/webp" | null {
  if (bytes.length >= 8 &&
    bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4E && bytes[3] === 0x47 &&
    bytes[4] === 0x0D && bytes[5] === 0x0A && bytes[6] === 0x1A && bytes[7] === 0x0A) {
    return "image/png";
  }
  if (bytes.length >= 3 && bytes[0] === 0xFF && bytes[1] === 0xD8 && bytes[2] === 0xFF) {
    return "image/jpeg";
  }
  if (bytes.length >= 12 &&
    bytes[0] === 0x52 && bytes[1] === 0x49 && bytes[2] === 0x46 && bytes[3] === 0x46 &&
    bytes[8] === 0x57 && bytes[9] === 0x45 && bytes[10] === 0x42 && bytes[11] === 0x50) {
    return "image/webp";
  }
  return null;
}

/** Strips JPEG APP1-APP15 metadata (EXIF/GPS/XMP) and comments without touching pixel entropy data. */
function stripJpegMetadata(bytes: Uint8Array): { clean: Uint8Array; width: number; height: number } {
  const chunks: Uint8Array[] = [bytes.slice(0, 2)]; // SOI
  let pos = 2;
  let width = 0;
  let height = 0;

  while (pos + 4 <= bytes.length) {
    if (bytes[pos] !== 0xFF) break;
    const marker = bytes[pos + 1];
    if (marker === 0xDA) {
      // Start of Scan: copy remainder unchanged
      chunks.push(bytes.slice(pos));
      break;
    }
    if (marker === 0xD9) {
      chunks.push(bytes.slice(pos, pos + 2));
      break;
    }
    const segLen = (bytes[pos + 2] << 8) | bytes[pos + 3];
    if (segLen < 2 || pos + 2 + segLen > bytes.length) {
      throw new Error("CORRUPT_JPEG");
    }
    // Extract SOF0/SOF1/SOF2 dimensions
    if (marker === 0xC0 || marker === 0xC1 || marker === 0xC2) {
      height = (bytes[pos + 5] << 8) | bytes[pos + 6];
      width = (bytes[pos + 7] << 8) | bytes[pos + 8];
    }
    // Drop APP1 (EXIF/GPS/XMP), APP2-APP15 metadata, and COM comments
    const drop = (marker >= 0xE1 && marker <= 0xEF) || marker === 0xFE;
    if (!drop) {
      chunks.push(bytes.slice(pos, pos + 2 + segLen));
    }
    pos += 2 + segLen;
  }

  const totalLen = chunks.reduce((sum, c) => sum + c.length, 0);
  const clean = new Uint8Array(totalLen);
  let offset = 0;
  for (const c of chunks) {
    clean.set(c, offset);
    offset += c.length;
  }
  return { clean, width, height };
}

/** Strips PNG ancillary metadata chunks (tEXt, iTXt, zTXt, eXIf) while keeping image chunks intact. */
function stripPngMetadata(bytes: Uint8Array): { clean: Uint8Array; width: number; height: number } {
  const chunks: Uint8Array[] = [bytes.slice(0, 8)]; // signature
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  let pos = 8;
  let width = 0;
  let height = 0;

  while (pos + 12 <= bytes.length) {
    const length = view.getUint32(pos, false);
    const type = String.fromCharCode(bytes[pos + 4], bytes[pos + 5], bytes[pos + 6], bytes[pos + 7]);
    const total = 12 + length;
    if (pos + total > bytes.length) throw new Error("CORRUPT_PNG");
    if (type === "IHDR" && length >= 8) {
      width = view.getUint32(pos + 8, false);
      height = view.getUint32(pos + 12, false);
    }
    const drop = type === "eXIf" || type === "tEXt" || type === "iTXt" || type === "zTXt";
    if (!drop) {
      chunks.push(bytes.slice(pos, pos + total));
    }
    pos += total;
    if (type === "IEND") break;
  }

  const totalLen = chunks.reduce((sum, c) => sum + c.length, 0);
  const clean = new Uint8Array(totalLen);
  let offset = 0;
  for (const c of chunks) {
    clean.set(c, offset);
    offset += c.length;
  }
  return { clean, width, height };
}

/** Strips WebP EXIF/XMP metadata chunks and reads VP8/VP8L/VP8X dimensions. */
function stripWebpMetadata(bytes: Uint8Array): { clean: Uint8Array; width: number; height: number } {
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  let pos = 12;
  let width = 0;
  let height = 0;
  const kept: Uint8Array[] = [];

  while (pos + 8 <= bytes.length) {
    const fourcc = String.fromCharCode(bytes[pos], bytes[pos + 1], bytes[pos + 2], bytes[pos + 3]);
    const size = view.getUint32(pos + 4, true);
    const padded = size + (size & 1);
    const total = 8 + padded;
    if (pos + 8 + size > bytes.length) throw new Error("CORRUPT_WEBP");

    if (fourcc === "VP8X" && size >= 10) {
      width = 1 + (bytes[pos + 12] | (bytes[pos + 13] << 8) | (bytes[pos + 14] << 16));
      height = 1 + (bytes[pos + 15] | (bytes[pos + 16] << 8) | (bytes[pos + 17] << 16));
    } else if (fourcc === "VP8L" && size >= 5) {
      const b0 = bytes[pos + 9], b1 = bytes[pos + 10], b2 = bytes[pos + 11], b3 = bytes[pos + 12];
      width = 1 + (((b1 & 0x3F) << 8) | b0);
      height = 1 + (((b3 & 0x0F) << 10) | (b2 << 2) | ((b1 & 0xC0) >> 6));
    } else if (fourcc === "VP8 " && size >= 10 && bytes[pos + 11] === 0x9D && bytes[pos + 12] === 0x01 && bytes[pos + 13] === 0x2A) {
      width = view.getUint16(pos + 14, true) & 0x3FFF;
      height = view.getUint16(pos + 16, true) & 0x3FFF;
    }

    if (fourcc !== "EXIF" && fourcc !== "XMP ") {
      kept.push(bytes.slice(pos, Math.min(pos + total, bytes.length)));
    }
    pos += total;
  }

  const payloadLen = kept.reduce((s, c) => s + c.length, 0);
  const clean = new Uint8Array(12 + payloadLen);
  clean.set(bytes.slice(0, 12), 0);
  new DataView(clean.buffer).setUint32(4, 4 + payloadLen, true);
  let off = 12;
  for (const c of kept) {
    clean.set(c, off);
    off += c.length;
  }
  return { clean, width, height };
}

export function inspectAndStripImage(bytes: Uint8Array): ImageInspection {
  const mime = detectMime(bytes);
  if (!mime) throw new Error("UNSUPPORTED_MAGIC_BYTES");

  let width = 0;
  let height = 0;
  let clean = bytes;

  if (mime === "image/jpeg") {
    const out = stripJpegMetadata(bytes);
    clean = out.clean;
    width = out.width;
    height = out.height;
  } else if (mime === "image/png") {
    const out = stripPngMetadata(bytes);
    clean = out.clean;
    width = out.width;
    height = out.height;
  } else {
    const out = stripWebpMetadata(bytes);
    clean = out.clean;
    width = out.width;
    height = out.height;
  }

  if (width <= 0 || height <= 0 || width > MAX_DIM || height > MAX_DIM) {
    throw new Error("IMAGE_DIMENSION_CAP_EXCEEDED");
  }

  return { mimeType: mime, width, height, strippedBytes: clean };
}
