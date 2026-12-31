import '../schema/template_schema.dart';

/// Pixel rectangle within the rendered canvas (including bleed offset).
class PixelRect {
  const PixelRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final double x;
  final double y;
  final double width;
  final double height;

  @override
  bool operator ==(Object other) =>
      other is PixelRect &&
      other.x == x &&
      other.y == y &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(x, y, width, height);
}

/// Metrics returned by an injected [TextMeasurer] adapter.
class TextLayoutMetrics {
  const TextLayoutMetrics({
    required this.lineCount,
    required this.width,
    required this.height,
  });

  final int lineCount;
  final double width;
  final double height;
}

/// Result of bounded auto-fit search.
class FittedTextResult {
  const FittedTextResult({
    required this.fontSize,
    required this.iterations,
    required this.truncated,
  });

  final double fontSize;
  final int iterations;
  final bool truncated;
}

/// Headless text measurement interface implemented by Flutter's `TextPainter`
/// in production and by deterministic fakes in pure-Dart unit tests.
abstract interface class TextMeasurer {
  TextLayoutMetrics measure({
    required String text,
    required String font,
    required double fontSize,
    required double maxWidth,
    required int maxLines,
  });
}

/// Computes pixel geometry and bounded auto-fit font sizes.
class LayoutEngine {
  const LayoutEngine._();

  /// Hard iteration cap guaranteeing auto-fit never stalls the UI thread.
  static const int maxAutoFitIterations = 16;

  /// Returns full pixel size (trim + 2*bleed) at [dpi].
  static PixelSize canvasPixelSize(CanvasSize size, {int dpi = 300}) {
    return size.toPixelSize(dpi: dpi);
  }

  /// Returns the trim area rectangle inside the full bleed-included canvas.
  static PixelRect trimRect(CanvasSize size, {int dpi = 300}) {
    final double scale = _unitToPxScale(size.unit, dpi);
    final double bleedPx = size.bleed * scale;
    final double trimW = size.w * scale;
    final double trimH = size.h * scale;
    return PixelRect(x: bleedPx, y: bleedPx, width: trimW, height: trimH);
  }

  /// Resolves a fractional [box] relative to the trim area into canvas pixels.
  static PixelRect resolveBox(
    CanvasSize size,
    FractionalBox box, {
    int dpi = 300,
  }) {
    final PixelRect trim = trimRect(size, dpi: dpi);
    return PixelRect(
      x: trim.x + (box.x * trim.width),
      y: trim.y + (box.y * trim.height),
      width: box.w * trim.width,
      height: box.h * trim.height,
    );
  }

  /// Bounded binary search for the largest font size in
  /// `[minFontSize, maxFontSize]` that fits inside [bounds] and [maxLines].
  static FittedTextResult fitText({
    required String text,
    required String font,
    required PixelRect bounds,
    required int maxLines,
    required bool autoFit,
    required double minFontSize,
    required double maxFontSize,
    required TextMeasurer measurer,
  }) {
    if (!autoFit || text.isEmpty) {
      return FittedTextResult(
        fontSize: maxFontSize,
        iterations: 0,
        truncated: false,
      );
    }

    double low = minFontSize;
    double high = maxFontSize;
    double best = minFontSize;
    int iterations = 0;
    bool everFit = false;

    for (int i = 0; i < maxAutoFitIterations; i++) {
      iterations++;
      final double mid = (low + high) / 2.0;
      final TextLayoutMetrics metrics = measurer.measure(
        text: text,
        font: font,
        fontSize: mid,
        maxWidth: bounds.width,
        maxLines: maxLines,
      );
      final bool fits =
          metrics.lineCount <= maxLines &&
          metrics.width <= bounds.width &&
          metrics.height <= bounds.height;
      if (fits) {
        everFit = true;
        best = mid;
        low = mid;
      } else {
        high = mid;
      }
      if ((high - low) < 0.25) {
        break;
      }
    }

    return FittedTextResult(
      fontSize: double.parse(best.toStringAsFixed(2)),
      iterations: iterations,
      truncated: !everFit,
    );
  }

  static double _unitToPxScale(CanvasUnit unit, int dpi) {
    if (unit == CanvasUnit.px) {
      return 1.0;
    }
    return dpi / 25.4;
  }
}
