import 'contrast.dart';

/// Supported canvas size units.
enum CanvasUnit { mm, px }

/// Supported image fit modes.
enum ImageFit { cover, contain }

/// Supported geometric frame shapes for photos and decorative layers.
enum ShapeKind {
  rect,
  rounded,
  circle,
  diamond,
  hexagon,
  arch,
  pill,
  starburst,
  checker,
  sunburst,
}

/// Supported text horizontal alignments.
enum TextAlignMode { left, center, right }

/// Thrown when a template JSON or binding violates strict schema/security bounds.
class TemplateValidationException implements Exception {
  const TemplateValidationException(this.code, this.message, {this.path});

  final String code;
  final String message;
  final String? path;

  @override
  String toString() {
    final String location = path == null ? '' : ' at $path';
    return 'TemplateValidationException($code$location): $message';
  }
}

/// Immutable trim dimensions and bleed definition.
class CanvasSize {
  const CanvasSize({
    required this.w,
    required this.h,
    required this.unit,
    required this.bleed,
  });

  final double w;
  final double h;
  final CanvasUnit unit;
  final double bleed;

  /// Converts trim + bleed dimensions to exact pixel size at [dpi].
  /// For `unit == CanvasUnit.px`, bleed is treated as pixels and [dpi] is ignored.
  PixelSize toPixelSize({int dpi = 300}) {
    if (dpi <= 0 || dpi > 600) {
      throw const TemplateValidationException(
        'INVALID_DPI',
        'DPI must be between 1 and 600',
      );
    }
    if (unit == CanvasUnit.px) {
      final int pxW = (w + (bleed * 2)).round();
      final int pxH = (h + (bleed * 2)).round();
      return PixelSize(width: pxW, height: pxH);
    }
    const double mmPerInch = 25.4;
    final int pxW = (((w + (bleed * 2)) / mmPerInch) * dpi).round();
    final int pxH = (((h + (bleed * 2)) / mmPerInch) * dpi).round();
    return PixelSize(width: pxW, height: pxH);
  }
}

/// Integer pixel dimensions.
class PixelSize {
  const PixelSize({required this.width, required this.height});

  final int width;
  final int height;

  @override
  bool operator ==(Object other) =>
      other is PixelSize && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(width, height);

  @override
  String toString() => '${width}x$height';
}

/// Fractional box relative to trim size `[x, y, width, height]`.
class FractionalBox {
  const FractionalBox({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  final double x;
  final double y;
  final double w;
  final double h;
}

/// Named color slots with deterministic WCAG contrast derivation.
class ColorPalette {
  const ColorPalette({
    required this.primary,
    required this.accent,
    required this.text,
    this.background = '#FFFFFF',
  });

  final String primary;
  final String accent;
  final String text;
  final String background;

  /// Resolves either an explicit `#RRGGBB` hex or a derived token (`$primary`,
  /// `$primaryText`, `$accent`, `$accentText`, `$text`, `$background`, `$backgroundText`).
  String resolve(String token) {
    switch (token) {
      case r'$primary':
        return primary;
      case r'$primaryText':
        return ContrastResolver.pickReadableTextHex(primary);
      case r'$accent':
        return accent;
      case r'$accentText':
        return ContrastResolver.pickReadableTextHex(accent);
      case r'$text':
        return text;
      case r'$background':
        return background;
      case r'$backgroundText':
        return ContrastResolver.pickReadableTextHex(background);
      default:
        // Validator guarantees any non-token string is a strict `#RRGGBB`.
        ContrastResolver.parseHexColor(token);
        return token.toUpperCase();
    }
  }

  /// Returns a copy overriding one or more base color slots.
  ColorPalette copyWith({
    String? primary,
    String? accent,
    String? text,
    String? background,
  }) {
    return ColorPalette(
      primary: primary ?? this.primary,
      accent: accent ?? this.accent,
      text: text ?? this.text,
      background: background ?? this.background,
    );
  }
}

/// Base class for all validated template layers.
sealed class TemplateLayer {
  const TemplateLayer({required this.box});

  final FractionalBox box;
}

/// Solid or outlined geometric shape layer (panels, ribbons, badges, rings).
final class RectLayer extends TemplateLayer {
  const RectLayer({
    required super.box,
    required this.fill,
    this.cornerRadius = 0,
    this.shape = ShapeKind.rect,
    this.rotationDeg = 0,
    this.borderColor,
    this.borderWidth = 0,
  });

  final String fill;
  final double cornerRadius;
  final ShapeKind shape;
  final double rotationDeg;
  final String? borderColor;
  final double borderWidth;
}

/// Image layer bound to a validated asset key (never an arbitrary URL).
final class ImageLayer extends TemplateLayer {
  const ImageLayer({
    required super.box,
    required this.bind,
    required this.fit,
    this.shape = ShapeKind.rect,
    this.borderColor,
    this.borderWidth = 0,
  });

  final String bind;
  final ImageFit fit;
  final ShapeKind shape;
  final String? borderColor;
  final double borderWidth;
}

/// Text layer bound to typed user/business content.
final class TextLayer extends TemplateLayer {
  const TextLayer({
    required super.box,
    required this.bind,
    required this.color,
    required this.font,
    required this.maxLines,
    required this.autoFit,
    this.align = TextAlignMode.left,
    this.minFontSize = 10,
    this.maxFontSize = 96,
    this.fallbackText = '',
  });

  final String bind;
  final String color;
  final String font;
  final int maxLines;
  final bool autoFit;
  final TextAlignMode align;
  final double minFontSize;
  final double maxFontSize;
  final String fallbackText;
}

/// Immutable, validated template schema (`schemaVersion == 1`).
class TemplateSchema {
  const TemplateSchema({
    required this.schemaVersion,
    required this.size,
    required this.colors,
    required this.layers,
  });

  final int schemaVersion;
  final CanvasSize size;
  final ColorPalette colors;
  final List<TemplateLayer> layers;
}

/// Typed bindings supplied by the app to populate a template safely.
/// No untrusted URLs or raw SQL/Supabase maps are accepted here.
class TemplateBindings {
  const TemplateBindings({
    this.texts = const <String, String>{},
    this.imageAssetIds = const <String, String>{},
  });

  final Map<String, String> texts;
  final Map<String, String> imageAssetIds;
}
