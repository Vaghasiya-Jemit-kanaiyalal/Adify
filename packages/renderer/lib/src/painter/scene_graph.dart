import '../layout/layout_engine.dart';
import '../schema/contrast.dart';
import '../schema/template_schema.dart';
import '../schema/template_validator.dart';

/// Fractional translation + resize transform applied to an individual template
/// layer during interactive editing (Canva-style move & squeeze/stretch).
/// All deltas are strictly finite and clamped to safe bounds.
class LayerOffset {
  const LayerOffset({
    required this.dx,
    required this.dy,
    this.dw = 0,
    this.dh = 0,
  });

  final double dx;
  final double dy;
  final double dw;
  final double dh;

  static const LayerOffset zero = LayerOffset(dx: 0, dy: 0);

  LayerOffset clamped() {
    final double sx = dx.isFinite ? dx.clamp(-0.8, 0.8) : 0.0;
    final double sy = dy.isFinite ? dy.clamp(-0.8, 0.8) : 0.0;
    final double sw = dw.isFinite ? dw.clamp(-0.9, 1.2) : 0.0;
    final double sh = dh.isFinite ? dh.clamp(-0.9, 1.2) : 0.0;
    return LayerOffset(dx: sx, dy: sy, dw: sw, dh: sh);
  }

  @override
  bool operator ==(Object other) =>
      other is LayerOffset &&
      other.dx == dx &&
      other.dy == dy &&
      other.dw == dw &&
      other.dh == dh;

  @override
  int get hashCode => Object.hash(dx, dy, dw, dh);
}

/// Fractional translation + zoom + tilt transform applied strictly inside an
/// image layer's clipped frame shape (`zoom`: 1.0–3.5, `offsetX/Y`: -0.8–0.8,
/// `rotationDeg`: -45–45). All values are strictly finite and clamped.
class PhotoTransform {
  const PhotoTransform({
    this.zoom = 1.0,
    this.offsetX = 0.0,
    this.offsetY = 0.0,
    this.rotationDeg = 0.0,
  });

  final double zoom;
  final double offsetX;
  final double offsetY;
  final double rotationDeg;

  static const PhotoTransform identity = PhotoTransform();

  bool get isIdentity =>
      zoom == 1.0 && offsetX == 0.0 && offsetY == 0.0 && rotationDeg == 0.0;

  PhotoTransform copyWith({
    double? zoom,
    double? offsetX,
    double? offsetY,
    double? rotationDeg,
  }) {
    return PhotoTransform(
      zoom: zoom ?? this.zoom,
      offsetX: offsetX ?? this.offsetX,
      offsetY: offsetY ?? this.offsetY,
      rotationDeg: rotationDeg ?? this.rotationDeg,
    ).clamped();
  }

  PhotoTransform clamped() {
    final double z = zoom.isFinite ? zoom.clamp(1.0, 3.5) : 1.0;
    final double ox = offsetX.isFinite ? offsetX.clamp(-0.8, 0.8) : 0.0;
    final double oy = offsetY.isFinite ? offsetY.clamp(-0.8, 0.8) : 0.0;
    final double rot = rotationDeg.isFinite ? rotationDeg.clamp(-45.0, 45.0) : 0.0;
    return PhotoTransform(
      zoom: z,
      offsetX: ox,
      offsetY: oy,
      rotationDeg: rot,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PhotoTransform &&
      other.zoom == zoom &&
      other.offsetX == offsetX &&
      other.offsetY == offsetY &&
      other.rotationDeg == rotationDeg;

  @override
  int get hashCode => Object.hash(zoom, offsetX, offsetY, rotationDeg);
}

/// Base class for all pure-Dart render commands emitted into a [RenderScene].
sealed class RenderCommand {
  const RenderCommand({required this.bounds, this.layerIndex = -1});

  final PixelRect bounds;
  final int layerIndex;
}

final class DrawRectCommand extends RenderCommand {
  const DrawRectCommand({
    required super.bounds,
    super.layerIndex = -1,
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
    super.layerIndex = -1,
    required this.assetId,
    required this.fit,
    this.bind = 'photo',
    this.shape = ShapeKind.rect,
    this.borderColorHex,
    this.borderWidthPx = 0,
    this.photoTransform = PhotoTransform.identity,
  });

  final String assetId;
  final ImageFit fit;
  final String bind;
  final ShapeKind shape;
  final String? borderColorHex;
  final double borderWidthPx;
  final PhotoTransform photoTransform;
}

final class DrawTextCommand extends RenderCommand {
  const DrawTextCommand({
    required super.bounds,
    super.layerIndex = -1,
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
    String? textColorOverride,
    Map<int, String> layerTextColors = const <int, String>{},
    ShapeKind? photoShapeOverride,
    double? photoBorderWidthOverride,
    Map<String, PhotoTransform> photoTransforms = const <String, PhotoTransform>{},
    Map<int, LayerOffset> layerOffsets = const <int, LayerOffset>{},
    bool emitImagePlaceholders = false,
    int dpi = 300,
  }) {
    final ColorPalette palette = paletteOverride ?? schema.colors;
    String? safeTextColorHex;
    if (textColorOverride != null && textColorOverride.trim().isNotEmpty) {
      ContrastResolver.parseHexColor(textColorOverride);
      safeTextColorHex = textColorOverride.trim().toUpperCase();
    }
    final Map<int, String> safeLayerTextColors = <int, String>{};
    for (final MapEntry<int, String> entry in layerTextColors.entries) {
      final String rawHex = entry.value.trim();
      if (rawHex.isNotEmpty) {
        ContrastResolver.parseHexColor(rawHex);
        safeLayerTextColors[entry.key] = rawHex.toUpperCase();
      }
    }
    final PixelSize pixelSize = LayoutEngine.canvasPixelSize(
      schema.size,
      dpi: dpi,
    );
    final PixelRect trim = LayoutEngine.trimRect(schema.size, dpi: dpi);
    final List<RenderCommand> commands = <RenderCommand>[];

    for (int i = 0; i < schema.layers.length; i++) {
      final TemplateLayer layer = schema.layers[i];
      final LayerOffset offset =
          (layerOffsets[i] ?? LayerOffset.zero).clamped();
      final bool isUnchanged = offset.dx == 0 &&
          offset.dy == 0 &&
          offset.dw == 0 &&
          offset.dh == 0;
      final FractionalBox movedBox = isUnchanged
          ? layer.box
          : FractionalBox(
              x: layer.box.x + offset.dx,
              y: layer.box.y + offset.dy,
              w: (layer.box.w + offset.dw).clamp(0.06, 1.4),
              h: (layer.box.h + offset.dh).clamp(0.04, 1.4),
            );
      final PixelRect bounds = LayoutEngine.resolveBox(
        schema.size,
        movedBox,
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
              layerIndex: i,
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
              layerIndex: i,
              assetId: safeAssetId,
              fit: layer.fit,
              bind: layer.bind,
              shape: effectiveShape,
              borderColorHex: effectiveBorderHex,
              borderWidthPx: effectiveBorderFrac * minSide,
              photoTransform:
                  (photoTransforms[layer.bind] ?? PhotoTransform.identity)
                      .clamped(),
            ),
          );

        case TextLayer():
          final String rawText = bindings.texts[layer.bind] ?? layer.fallbackText;
          final String safeText = TemplateValidator.sanitizeText(rawText);
          if (safeText.isEmpty) {
            continue;
          }
          // Template font bounds are authored at 300 DPI reference. Scale them
          // proportionally on millimeter templates so live preview (120 DPI),
          // mockup (240 DPI), and print export (300 DPI) match identically.
          final double fontScale =
              schema.size.unit == CanvasUnit.mm ? (dpi / 300.0) : 1.0;
          final FittedTextResult fit = LayoutEngine.fitText(
            text: safeText,
            font: layer.font,
            bounds: bounds,
            maxLines: layer.maxLines,
            autoFit: layer.autoFit,
            minFontSize: layer.minFontSize * fontScale,
            maxFontSize: layer.maxFontSize * fontScale,
            measurer: measurer,
          );
          commands.add(
            DrawTextCommand(
              bounds: bounds,
              layerIndex: i,
              text: safeText,
              colorHex: safeLayerTextColors[i] ??
                  safeTextColorHex ??
                  palette.resolve(layer.color),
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
