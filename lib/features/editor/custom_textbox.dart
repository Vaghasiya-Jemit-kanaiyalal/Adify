import 'package:postermint_renderer/postermint_renderer.dart';

/// User-added extra free-floating textbox placed on any card, poster, menu,
/// or story. Strictly bounded for 3 GB RAM devices (`maxBoxes = 12`).
class CustomTextBox {
  const CustomTextBox({
    required this.id,
    required this.text,
    required this.x,
    required this.y,
    this.fontSizeFrac = 0.055,
    this.colorHex = '#FFFFFF',
  });

  static const int maxBoxes = 12;
  static const int maxTextChars = 200;

  final String id;
  final String text;

  /// Normalized center position in `[0.02..0.98]`.
  final double x;
  final double y;

  /// Font size as a fraction of the canvas shorter side (`0.025..0.16`).
  final double fontSizeFrac;

  /// Strict `#RRGGBB` hex color.
  final String colorHex;

  CustomTextBox copyWith({
    String? text,
    double? x,
    double? y,
    double? fontSizeFrac,
    String? colorHex,
  }) {
    final String safeText = TemplateValidator.sanitizeText(text ?? this.text);
    final String clipped = safeText.length <= maxTextChars
        ? safeText
        : safeText.substring(0, maxTextChars);
    final double nx = (x ?? this.x).isFinite ? (x ?? this.x).clamp(0.02, 0.98) : 0.5;
    final double ny = (y ?? this.y).isFinite ? (y ?? this.y).clamp(0.02, 0.98) : 0.5;
    final double nfs = (fontSizeFrac ?? this.fontSizeFrac).isFinite
        ? (fontSizeFrac ?? this.fontSizeFrac).clamp(0.025, 0.16)
        : 0.055;
    final String rawHex = (colorHex ?? this.colorHex).trim().toUpperCase();
    // Validate hex color strictly.
    ContrastResolver.parseHexColor(rawHex);
    return CustomTextBox(
      id: id,
      text: clipped,
      x: nx,
      y: ny,
      fontSizeFrac: nfs,
      colorHex: rawHex,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CustomTextBox &&
      other.id == id &&
      other.text == text &&
      other.x == x &&
      other.y == y &&
      other.fontSizeFrac == fontSizeFrac &&
      other.colorHex == colorHex;

  @override
  int get hashCode => Object.hash(id, text, x, y, fontSizeFrac, colorHex);
}
