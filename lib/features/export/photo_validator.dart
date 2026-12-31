import 'dart:typed_data';

/// Result of validating a user-selected image before upload or local render.
/// Authoritative validation & EXIF/GPS stripping still runs server-side in `finalize-upload`.
sealed class PhotoValidationResult {
  const PhotoValidationResult();
}

final class ValidPhoto extends PhotoValidationResult {
  const ValidPhoto({required this.mimeType, required this.extension});

  final String mimeType;
  final String extension;
}

final class InvalidPhoto extends PhotoValidationResult {
  const InvalidPhoto(this.code, this.reason);

  final String code;
  final String reason;
}

class PhotoValidator {
  const PhotoValidator._();

  static const int maxBytes = 10 * 1024 * 1024; // 10 MB pre-compression limit

  /// Checks magic bytes (never trusts file extension alone) and blocks SVGs (`S-08`).
  static PhotoValidationResult validateBytes(
    Uint8List bytes, {
    String? fileName,
  }) {
    if (bytes.isEmpty) {
      return const InvalidPhoto('empty_file', 'Selected file is empty.');
    }
    if (bytes.length > maxBytes) {
      return const InvalidPhoto(
        'file_too_large',
        'Image exceeds 10 MB limit.',
      );
    }

    final String lowerName = (fileName ?? '').toLowerCase().trim();
    if (lowerName.endsWith('.svg') || lowerName.endsWith('.svgz')) {
      return const InvalidPhoto('svg_blocked', 'SVG uploads are not allowed.');
    }

    // PNG magic bytes: 89 50 4E 47 0D 0A 1A 0A
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return const ValidPhoto(mimeType: 'image/png', extension: 'png');
    }

    // JPEG magic bytes: FF D8 FF
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return const ValidPhoto(mimeType: 'image/jpeg', extension: 'jpg');
    }

    // WebP magic bytes: RIFF....WEBP
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return const ValidPhoto(mimeType: 'image/webp', extension: 'webp');
    }

    return const InvalidPhoto(
      'unsupported_format',
      'Only valid JPEG, PNG, or WebP images are supported.',
    );
  }
}
