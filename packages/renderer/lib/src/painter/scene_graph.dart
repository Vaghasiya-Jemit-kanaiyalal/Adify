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
  });

  final String fillHex;
  final double cornerRadiusPx;
}

final class DrawImageCommand extends RenderCommand {
  const DrawImageCommand({
    required super.bounds,
    required this.assetId,
    required this.fit,
  });

  final String assetId;
  final ImageFit fit;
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
            ),
          );

        case ImageLayer():
          final String? rawAssetId = bindings.imageAssetIds[layer.bind];
          if (rawAssetId == null || rawAssetId.trim().isEmpty) {
            continue;
          }
          final String safeAssetId = TemplateValidator.validateAssetId(
            rawAssetId,
            path: 'bindings.imageAssetIds.${layer.bind}',
          );
          commands.add(
            DrawImageCommand(
              bounds: bounds,
              assetId: safeAssetId,
              fit: layer.fit,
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
