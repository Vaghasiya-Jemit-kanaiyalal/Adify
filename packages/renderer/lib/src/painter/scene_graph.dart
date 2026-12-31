import '../layout/layout_engine.dart';
import '../schema/template_schema.dart';
import '../schema/template_validator.dart';

/// Base class for pure-Dart render commands emitted into a [RenderScene].
sealed class RenderCommand {
  const RenderCommand({required this.bounds});

  final PixelRect bounds;
}

final class DrawRectCommand extends RenderCommand {
  const DrawRectCommand({
    required super.bounds,
    required this.fillHex,
    required this.cornerRadiusPx,
    this.shape = ShapeKind.rect,
    this.rotationDeg = 0,
    this.borderColorHex,
    this.borderWidthPx = 0,
  });

  final String fillHex;
  final double cornerRadiusPx;
  final ShapeKind shape;
  final double rotationDeg;
  final String? borderColorHex;
  final double borderWidthPx;
}

final class DrawImageCommand extends RenderCommand {
  const DrawImageCommand({
    required super.bounds,
    required this.assetId,
    required this.fit,
    this.shape = ShapeKind.rect,
    this.borderColorHex,
    this.borderWidthPx = 0,
  });

  final String assetId;
  final ImageFit fit;
  final ShapeKind shape;
  final String? borderColorHex;
  final double borderWidthPx;
}

final class DrawTextCommand extends RenderCommand {
  const DrawTextCommand({
    required super.bounds,
    required this.text,
    required this.colorHex,
    required this.font,
    required this.fontSize,
    required this.maxLines,
    required this.align,
    required this.truncated,
  });

  final String text;
  final String colorHex;
  final String font;
  final double fontSize;
  final int maxLines;
  final TextAlignMode align;
  final bool truncated;
}

/// Immutable scene graph consumable by Flutter `Canvas`, export isolates,
/// or headless golden tests.
class RenderScene {
  const RenderScene({
    required this.pixelSize,
    required this.trimRect,
    required this.backgroundHex,
    required this.commands,
  });

  final PixelSize pixelSize;
  final PixelRect trimRect;
  final String backgroundHex;
  final List<RenderCommand> commands;
}

/// Converts a validated [TemplateSchema] + typed [TemplateBindings] into a
/// deterministic [RenderScene].
class SceneBuilder {
  const SceneBuilder._();

  static RenderScene build({
    required TemplateSchema schema,
    required TemplateBindings bindings,
    required TextMeasurer measurer,
    ColorPalette? paletteOverride,
    ShapeKind? photoShapeOverride,
    double? photoBorderWidthOverride,
    bool emitImagePlaceholders = false,
    int dpi = 300,
  }) {
    final ColorPalette palette = paletteOverride ?? schema.colors;
    final PixelSize pixelSize = LayoutEngine.canvasPixelSize(
      schema.size,
      dpi: dpi,
    );
    final PixelRect trim = LayoutEngine.trimRect(schema.size, dpi: dpi);
    final List<RenderCommand> commands = <RenderCommand>[];

    for (final TemplateLayer layer in schema.layers) {
      final PixelRect bounds = LayoutEngine.resolveBox(
        schema.size,
        layer.box,
        dpi: dpi,
      );

      switch (layer) {
        case RectLayer():
          final double minSide = bounds.width < bounds.height
              ? bounds.width
              : bounds.height;
          commands.add(
            DrawRectCommand(
              bounds: bounds,
              fillHex: palette.resolve(layer.fill),
              cornerRadiusPx: layer.cornerRadius * minSide,
              shape: layer.shape,
              rotationDeg: layer.rotationDeg,
              borderColorHex: layer.borderColor == null
                  ? null
                  : palette.resolve(layer.borderColor!),
              borderWidthPx: layer.borderWidth * minSide,
            ),
          );

        case ImageLayer():
          final String? rawAssetId = bindings.imageAssetIds[layer.bind];
          final bool isEmpty = rawAssetId == null || rawAssetId.trim().isEmpty;
          if (isEmpty && !emitImagePlaceholders) {
            continue;
          }
          final String safeAssetId = isEmpty
              ? ''
              : TemplateValidator.validateAssetId(
                  rawAssetId,
                  path: 'bindings.imageAssetIds.${layer.bind}',
                );
          final double minSide = bounds.width < bounds.height
              ? bounds.width
              : bounds.height;
          final ShapeKind effectiveShape =
              (layer.bind == 'photo' && photoShapeOverride != null)
                  ? photoShapeOverride
                  : layer.shape;
          final double effectiveBorderFrac =
              (layer.bind == 'photo' && photoBorderWidthOverride != null)
                  ? photoBorderWidthOverride
                  : layer.borderWidth;
          final String? effectiveBorderHex = effectiveBorderFrac <= 0
              ? null
              : (layer.borderColor != null
                  ? palette.resolve(layer.borderColor!)
                  : palette.accent);
          commands.add(
            DrawImageCommand(
              bounds: bounds,
              assetId: safeAssetId,
              fit: layer.fit,
              shape: effectiveShape,
              borderColorHex: effectiveBorderHex,
              borderWidthPx: effectiveBorderFrac * minSide,
            ),
          );

        case TextLayer():
          final String rawText = bindings.texts[layer.bind] ?? layer.fallbackText;
          final String safeText = TemplateValidator.sanitizeText(rawText);
          if (safeText.isEmpty) {
            continue;
          }
          final FittedTextResult fit = LayoutEngine.fitText(
            text: safeText,
            font: layer.font,
            bounds: bounds,
            maxLines: layer.maxLines,
            autoFit: layer.autoFit,
            minFontSize: layer.minFontSize,
            maxFontSize: layer.maxFontSize,
            measurer: measurer,
          );
          commands.add(
            DrawTextCommand(
              bounds: bounds,
              text: safeText,
              colorHex: palette.resolve(layer.color),
              font: layer.font,
              fontSize: fit.fontSize,
              maxLines: layer.maxLines,
              align: layer.align,
              truncated: fit.truncated,
            ),
          );
      }
    }

    return RenderScene(
      pixelSize: pixelSize,
      trimRect: trim,
      backgroundHex: palette.background,
      commands: List<RenderCommand>.unmodifiable(commands),
    );
  }
}
