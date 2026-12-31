import 'dart:math' as math;

/// Deterministic WCAG 2.1 contrast helper for derived color tokens
/// (such as `$primaryText` and `$accentText`).
class ContrastResolver {
  const ContrastResolver._();

  static const int blackRgb = 0x000000;
  static const int whiteRgb = 0xFFFFFF;
  static const String blackHex = '#000000';
  static const String whiteHex = '#FFFFFF';

  /// Parses a strict `#RRGGBB` string into a 24-bit integer.
  static int parseHexColor(String hex) {
    final RegExp pattern = RegExp(r'^#([0-9A-Fa-f]{6})$');
    final Match? match = pattern.firstMatch(hex);
    if (match == null) {
      throw ArgumentError.value(hex, 'hex', 'Color must match #RRGGBB');
    }
    return int.parse(match.group(1)!, radix: 16);
  }

  /// Computes WCAG 2.1 relative luminance in `[0.0, 1.0]`.
  static double relativeLuminance(int rgb) {
    final double r = _linearize(((rgb >> 16) & 0xFF) / 255.0);
    final double g = _linearize(((rgb >> 8) & 0xFF) / 255.0);
    final double b = _linearize((rgb & 0xFF) / 255.0);
    return (0.2126 * r) + (0.7152 * g) + (0.0722 * b);
  }

  /// Computes WCAG 2.1 contrast ratio between two 24-bit RGB colors (`1..21`).
  static double contrastRatio(int rgbA, int rgbB) {
    final double lA = relativeLuminance(rgbA);
    final double lB = relativeLuminance(rgbB);
    final double lighter = math.max(lA, lB);
    final double darker = math.min(lA, lB);
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Deterministically picks `#000000` or `#FFFFFF`, whichever gives the
  /// higher WCAG 2.1 contrast ratio against [backgroundHex].
  ///
  /// For any 24-bit RGB color, the better of black/white is guaranteed
  /// to achieve at least `4.58:1` contrast (above WCAG AA `4.5:1`).
  static String pickReadableTextHex(String backgroundHex) {
    final int bg = parseHexColor(backgroundHex);
    final double whiteContrast = contrastRatio(bg, whiteRgb);
    final double blackContrast = contrastRatio(bg, blackRgb);
    return whiteContrast >= blackContrast ? whiteHex : blackHex;
  }

  static double _linearize(double channel) {
    if (channel <= 0.04045) {
      return channel / 12.92;
    }
    return math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }
}
