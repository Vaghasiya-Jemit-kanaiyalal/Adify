import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../core/security/order_link_validator.dart';
import '../editor/custom_textbox.dart';

/// Thin Flutter `TextMeasurer` adapter delegating shaping/measurement to
/// Flutter's HarfBuzz-backed `TextPainter` (supports EN/HI/GU conjuncts).
class FlutterTextMeasurer implements TextMeasurer {
  const FlutterTextMeasurer();

  @override
  TextLayoutMetrics measure({
    required String text,
    required String font,
    required double fontSize,
    required double maxWidth,
    required int maxLines,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: fontSize, height: 1.15),
      ),
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
    )..layout(maxWidth: maxWidth <= 0 ? 1 : maxWidth);

    final int lineCount = painter.computeLineMetrics().length;
    final double w = painter.width;
    final double h = painter.height;
    painter.dispose();

    return TextLayoutMetrics(
      lineCount: lineCount == 0 ? 1 : lineCount,
      width: w,
      height: h,
    );
  }
}

/// Builds a crisp vector [Path] for any allowlisted [ShapeKind].
Path buildShapePath(
  Rect rect,
  ShapeKind shape, {
  double cornerRadiusPx = 0,
}) {
  final Path path = Path();
  switch (shape) {
    case ShapeKind.rect:
      if (cornerRadiusPx > 0) {
        path.addRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(cornerRadiusPx)),
        );
      } else {
        path.addRect(rect);
      }

    case ShapeKind.rounded:
      final double r = cornerRadiusPx > 0
          ? cornerRadiusPx
          : rect.shortestSide * 0.14;
      path.addRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)));

    case ShapeKind.circle:
      final double side = rect.shortestSide;
      final Rect square = Rect.fromCenter(
        center: rect.center,
        width: side,
        height: side,
      );
      path.addOval(square);

    case ShapeKind.pill:
      path.addRRect(
        RRect.fromRectAndRadius(
          rect,
          Radius.circular(rect.shortestSide / 2),
        ),
      );

    case ShapeKind.diamond:
      path
        ..moveTo(rect.center.dx, rect.top)
        ..lineTo(rect.right, rect.center.dy)
        ..lineTo(rect.center.dx, rect.bottom)
        ..lineTo(rect.left, rect.center.dy)
        ..close();

    case ShapeKind.hexagon:
      final Offset c = rect.center;
      final double rx = rect.width / 2;
      final double ry = rect.height / 2;
      for (int i = 0; i < 6; i++) {
        final double angle = (math.pi / 3) * i - (math.pi / 2);
        final Offset pt = Offset(
          c.dx + (rx * math.cos(angle)),
          c.dy + (ry * math.sin(angle)),
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();

    case ShapeKind.arch:
      final double archRadius = rect.width / 2;
      final double shoulderY =
          (rect.top + archRadius).clamp(rect.top, rect.bottom);
      path
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, shoulderY)
        ..arcToPoint(
          Offset(rect.right, shoulderY),
          radius: Radius.circular(archRadius),
          clockwise: true,
        )
        ..lineTo(rect.right, rect.bottom)
        ..close();

    case ShapeKind.starburst:
      const int spikes = 12;
      final Offset c = rect.center;
      final double rxOuter = rect.width / 2;
      final double ryOuter = rect.height / 2;
      final double rxInner = rxOuter * 0.80;
      final double ryInner = ryOuter * 0.80;
      for (int i = 0; i < spikes * 2; i++) {
        final double angle = (math.pi / spikes) * i - (math.pi / 2);
        final bool isOuter = i.isEven;
        final double rx = isOuter ? rxOuter : rxInner;
        final double ry = isOuter ? ryOuter : ryInner;
        final Offset pt = Offset(
          c.dx + (rx * math.cos(angle)),
          c.dy + (ry * math.sin(angle)),
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();

    case ShapeKind.checker:
    case ShapeKind.sunburst:
      path.addRect(rect);
  }
  return path;
}

/// Shared pure-Flutter painter used by live preview (`SceneCanvas`), 300 DPI
/// PNG/PDF export, and flat-lay mockup export so every render matches 1:1.
void paintRenderScene(
  Canvas canvas,
  RenderScene scene, {
  ui.Image? photoImage,
  bool applyWatermark = false,
}) {
  final double w = scene.pixelSize.width.toDouble();
  final double h = scene.pixelSize.height.toDouble();

  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()..color = _parseColor(scene.backgroundHex),
  );

  for (final RenderCommand cmd in scene.commands) {
    final Rect rect = Rect.fromLTWH(
      cmd.bounds.x,
      cmd.bounds.y,
      cmd.bounds.width,
      cmd.bounds.height,
    );
    switch (cmd) {
      case DrawRectCommand():
        final bool rotated = cmd.rotationDeg.abs() > 0.01;
        if (rotated) {
          canvas.save();
          canvas.translate(rect.center.dx, rect.center.dy);
          canvas.rotate(cmd.rotationDeg * (math.pi / 180.0));
          canvas.translate(-rect.center.dx, -rect.center.dy);
        }
        if (cmd.shape == ShapeKind.checker) {
          _drawCheckerBand(
            canvas,
            rect,
            primaryColor: _parseColor(cmd.fillHex),
            secondaryColor: cmd.borderColorHex != null
                ? _parseColor(cmd.borderColorHex!)
                : const Color(0xFFFFFFFF),
          );
        } else if (cmd.shape == ShapeKind.sunburst) {
          _drawSunburstRays(
            canvas,
            rect,
            rayColor: _parseColor(cmd.fillHex),
          );
        } else {
          final Path path = buildShapePath(
            rect,
            cmd.shape,
            cornerRadiusPx: cmd.cornerRadiusPx,
          );
          canvas.drawPath(path, Paint()..color = _parseColor(cmd.fillHex));
          if (cmd.borderColorHex != null && cmd.borderWidthPx > 0) {
            canvas.drawPath(
              path,
              Paint()
                ..color = _parseColor(cmd.borderColorHex!)
                ..style = PaintingStyle.stroke
                ..strokeWidth = cmd.borderWidthPx,
            );
          }
        }
        if (rotated) {
          canvas.restore();
        }

      case DrawImageCommand():
        final Path clipPath = buildShapePath(
          rect,
          cmd.shape,
          cornerRadiusPx: cmd.shape == ShapeKind.rounded
              ? rect.shortestSide * 0.14
              : 0,
        );
        canvas.save();
        canvas.clipPath(clipPath);
        if (photoImage != null && cmd.assetId.isNotEmpty) {
          final BoxFit fit =
              cmd.fit == ImageFit.cover ? BoxFit.cover : BoxFit.contain;
          final FittedSizes fitted = applyBoxFit(
            fit,
            Size(photoImage.width.toDouble(), photoImage.height.toDouble()),
            rect.size,
          );
          final Rect src = Alignment.center.inscribe(
            fitted.source,
            Offset.zero &
                Size(photoImage.width.toDouble(), photoImage.height.toDouble()),
          );
          final Rect dst = Alignment.center.inscribe(fitted.destination, rect);
          canvas.drawImageRect(photoImage, src, dst, Paint());
        } else {
          _drawStyledPhotoPlaceholder(canvas, rect);
        }
        canvas.restore();
        if (cmd.borderColorHex != null && cmd.borderWidthPx > 0) {
          canvas.drawPath(
            clipPath,
            Paint()
              ..color = _parseColor(cmd.borderColorHex!)
              ..style = PaintingStyle.stroke
              ..strokeWidth = cmd.borderWidthPx,
          );
        }

      case DrawTextCommand():
        final bool isListBlock = cmd.maxLines >= 4;
        final TextPainter painter = TextPainter(
          text: TextSpan(
            text: cmd.text,
            style: TextStyle(
              color: _parseColor(cmd.colorHex),
              fontSize: cmd.fontSize,
              fontWeight: isListBlock ? FontWeight.w600 : FontWeight.w700,
              height: isListBlock ? 1.48 : 1.15,
            ),
          ),
          textAlign: _mapAlign(cmd.align),
          textDirection: TextDirection.ltr,
          maxLines: cmd.maxLines,
          ellipsis: '…',
        )..layout(minWidth: rect.width, maxWidth: rect.width);

        final double dy = isListBlock
            ? rect.top
            : rect.top + ((rect.height - painter.height) / 2);
        painter.paint(canvas, Offset(rect.left, dy < rect.top ? rect.top : dy));
        painter.dispose();
    }
  }

  if (applyWatermark) {
    final double wmSize = (h * 0.036).clamp(12.0, 44.0);
    final TextPainter wm = TextPainter(
      text: TextSpan(
        text: 'Made with PosterMint',
        style: TextStyle(
          color: const Color(0x99FFFFFF),
          fontSize: wmSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    wm.paint(canvas, Offset(w - wm.width - 14, h - wm.height - 10));
    wm.dispose();
  }
}

void _drawCheckerBand(
  Canvas canvas,
  Rect rect, {
  required Color primaryColor,
  required Color secondaryColor,
}) {
  const int rows = 2;
  final double tile = rect.height / rows;
  if (tile <= 0) {
    return;
  }
  final int cols = (rect.width / tile).ceil();
  canvas.save();
  canvas.clipRect(rect);
  canvas.drawRect(rect, Paint()..color = secondaryColor);
  final Paint darkPaint = Paint()..color = primaryColor;
  for (int r = 0; r < rows; r++) {
    for (int c = 0; c < cols; c++) {
      if ((r + c).isEven) {
        canvas.drawRect(
          Rect.fromLTWH(rect.left + (c * tile), rect.top + (r * tile), tile, tile),
          darkPaint,
        );
      }
    }
  }
  canvas.restore();
}

void _drawSunburstRays(
  Canvas canvas,
  Rect rect, {
  required Color rayColor,
}) {
  const int rays = 16;
  final Offset center = Offset(rect.center.dx, rect.top + rect.height * 0.44);
  final double radius = math.sqrt(rect.width * rect.width + rect.height * rect.height);
  final Paint paint = Paint()..color = rayColor.withValues(alpha: 0.22);
  canvas.save();
  canvas.clipRect(rect);
  const double step = (2 * math.pi) / rays;
  for (int i = 0; i < rays; i++) {
    final double a1 = i * step;
    final double a2 = a1 + (step * 0.45);
    final Path wedge = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(
        center.dx + radius * math.cos(a1),
        center.dy + radius * math.sin(a1),
      )
      ..lineTo(
        center.dx + radius * math.cos(a2),
        center.dy + radius * math.sin(a2),
      )
      ..close();
    canvas.drawPath(wedge, paint);
  }
  canvas.restore();
}

void _drawStyledPhotoPlaceholder(Canvas canvas, Rect rect) {
  final Paint bg = Paint()
    ..shader = ui.Gradient.linear(
      rect.topLeft,
      rect.bottomRight,
      const <Color>[Color(0xFF334155), Color(0xFF1E293B)],
    );
  canvas.drawRect(rect, bg);

  final double r = rect.shortestSide;
  final Offset c = rect.center;
  final Paint ring = Paint()
    ..color = const Color(0x33FFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = (r * 0.025).clamp(1.2, 6.0);
  canvas.drawCircle(c, r * 0.30, ring);
  canvas.drawCircle(c, r * 0.16, Paint()..color = const Color(0x22FFFFFF));

  final Paint mount = Paint()..color = const Color(0x38FFFFFF);
  final Path hill = Path()
    ..moveTo(c.dx - r * 0.18, c.dy + r * 0.11)
    ..lineTo(c.dx - r * 0.06, c.dy - r * 0.04)
    ..lineTo(c.dx + r * 0.04, c.dy + r * 0.06)
    ..lineTo(c.dx + r * 0.11, c.dy - r * 0.01)
    ..lineTo(c.dx + r * 0.19, c.dy + r * 0.11)
    ..close();
  canvas.drawPath(hill, mount);
  canvas.drawCircle(
    Offset(c.dx + r * 0.08, c.dy - r * 0.09),
    r * 0.04,
    mount,
  );
}

Color _parseColor(String hex) {
  final int rgb = ContrastResolver.parseHexColor(hex);
  return Color(0xFF000000 | rgb);
}

TextAlign _mapAlign(TextAlignMode mode) => switch (mode) {
      TextAlignMode.left => TextAlign.left,
      TextAlignMode.center => TextAlign.center,
      TextAlignMode.right => TextAlign.right,
    };

/// Computes the exact pixel rectangle of an individual [OrderLink] button inside [size].
/// Uses its independent `(xFrac, yFrac, wFrac, hFrac)` when moved/resized,
/// otherwise auto-arranges evenly along the bottom strip.
Rect computeOrderLinkRect(
  Size size,
  OrderLinkBarConfig config,
  int index,
) {
  final int count = config.links.length;
  final double defaultBarH =
      (size.height * config.size.barHeightFrac).clamp(18.0, 260.0);
  final double defaultBtnH = defaultBarH * 0.84;
  final double barW = size.width * 0.92;
  final double gap = barW * 0.03;
  final double defaultBtnW =
      count > 0 ? (barW - (gap * (count - 1))) / count : barW;
  final double barLeft = (size.width - barW) / 2;
  final double defaultLeft = barLeft + (index * (defaultBtnW + gap));
  final double defaultTop =
      size.height - defaultBarH - (size.height * 0.015) + ((defaultBarH - defaultBtnH) / 2);

  final OrderLink link = config.links[index];
  final double w = link.wFrac != null && link.wFrac!.isFinite
      ? (link.wFrac! * size.width).clamp(36.0, size.width)
      : defaultBtnW;
  final double h = link.hFrac != null && link.hFrac!.isFinite
      ? (link.hFrac! * size.height).clamp(16.0, size.height * 0.45)
      : defaultBtnH;
  final double left = link.xFrac != null && link.xFrac!.isFinite
      ? (link.xFrac! * size.width).clamp(0.0, (size.width - w).clamp(0.0, size.width))
      : defaultLeft.clamp(0.0, (size.width - w).clamp(0.0, size.width));
  final double top = link.yFrac != null && link.yFrac!.isFinite
      ? (link.yFrac! * size.height).clamp(0.0, (size.height - h).clamp(0.0, size.height))
      : defaultTop.clamp(0.0, (size.height - h).clamp(0.0, size.height));
  return Rect.fromLTWH(left, top, w, h);
}

Color _resolveOrderLinkColor(
  OrderLink link,
  OrderLinkBarConfig config,
  ColorPalette? palette,
) {
  switch (config.colorMode) {
    case OrderLinkColorMode.matchCard:
      final String hex = palette?.accent ?? '#4338CA';
      return Color(0xFF000000 | ContrastResolver.parseHexColor(hex));
    case OrderLinkColorMode.custom:
      final String? custom = config.customColorHex;
      if (custom != null && custom.trim().isNotEmpty) {
        return Color(0xFF000000 | ContrastResolver.parseHexColor(custom));
      }
      return Color(link.type.colorValue);
    case OrderLinkColorMode.brand:
      return Color(link.type.colorValue);
  }
}

/// Renders each [OrderLink] independently as a sleek pill button OR underlined
/// text link (`Swiggy`, `Zomato`, `Website` or custom label).
void paintOrderLinksBar(
  Canvas canvas,
  Size size,
  OrderLinkBarConfig config, {
  ColorPalette? palette,
}) {
  final List<OrderLink> links = config.links;
  if (links.isEmpty) {
    return;
  }

  for (int i = 0; i < links.length; i++) {
    final OrderLink link = links[i];
    final Rect slotRect = computeOrderLinkRect(size, config, i);
    final double fontSize =
        (slotRect.height * config.size.fontFactor).clamp(7.0, 64.0);
    final Color accentColor = _resolveOrderLinkColor(link, config, palette);
    final String accentHex =
        '#${(accentColor.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

    if (config.style == OrderLinkStyle.text) {
      final RRect strip = RRect.fromRectAndRadius(
        slotRect,
        Radius.circular(slotRect.height * 0.35),
      );
      canvas.drawRRect(strip, Paint()..color = const Color(0xCC0F172A));
    } else {
      final RRect pill = RRect.fromRectAndRadius(
        slotRect,
        Radius.circular(slotRect.height / 2),
      );
      canvas.drawRRect(
        pill.shift(const Offset(0, 2)),
        Paint()
          ..color = const Color(0x44000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawRRect(pill, Paint()..color = accentColor);
    }

    final Color textColor = config.style == OrderLinkStyle.button
        ? Color(
            0xFF000000 |
                ContrastResolver.parseHexColor(
                  ContrastResolver.pickReadableTextHex(accentHex),
                ),
          )
        : accentColor;
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: '${link.displayLabel} →',
        style: TextStyle(
          color: textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          decoration: config.style == OrderLinkStyle.text
              ? TextDecoration.underline
              : TextDecoration.none,
          decorationColor: textColor,
        ),
      ),
      textAlign: TextAlign.center,
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: (slotRect.width - 8).clamp(8.0, size.width));
    tp.paint(
      canvas,
      Offset(
        slotRect.center.dx - (tp.width / 2),
        slotRect.center.dy - (tp.height / 2),
      ),
    );
    tp.dispose();
  }
}

/// Renders user-added extra free-floating textboxes at their exact dragged coordinates.
void paintCustomTextBoxes(
  Canvas canvas,
  Size size,
  List<CustomTextBox> boxes,
) {
  if (boxes.isEmpty) {
    return;
  }
  final double minSide = size.width < size.height ? size.width : size.height;
  for (final CustomTextBox box in boxes) {
    if (box.text.trim().isEmpty) {
      continue;
    }
    final double fontSize = (box.fontSizeFrac * minSide).clamp(6.0, 220.0);
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: box.text,
        style: TextStyle(
          color: _parseColor(box.colorHex),
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          height: 1.15,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 4,
    )..layout(maxWidth: size.width * 0.88);
    final Offset topLeft = Offset(
      (box.x * size.width) - (tp.width / 2),
      (box.y * size.height) - (tp.height / 2),
    );
    tp.paint(canvas, topLeft);
    tp.dispose();
  }
}

/// Renders a validated pure-Dart [TemplateSchema] + [TemplateBindings] directly
/// onto a Flutter [Canvas] using `SceneBuilder` from `packages/renderer`.
class SceneCanvas extends StatelessWidget {
  const SceneCanvas({
    required this.schema,
    required this.bindings,
    this.paletteOverride,
    this.textColorOverride,
    this.photoImage,
    this.photoShapeOverride,
    this.photoBorderWidthOverride,
    this.layerOffsets = const <int, LayerOffset>{},
    this.customTextBoxes = const <CustomTextBox>[],
    this.orderLinkBar = const OrderLinkBarConfig(),
    this.selectedOrderLinkType,
    this.onTapOrderLink,
    this.onSelectOrderLink,
    this.onUpdateOrderLinkRect,
    this.interactiveMove = false,
    this.selectedLayerIndex,
    this.selectedCustomBoxId,
    this.onSelectLayer,
    this.onSelectCustomBox,
    this.onDragLayerDelta,
    this.onResizeLayerDelta,
    this.onDragCustomBoxDelta,
    this.onResizeCustomBoxDelta,
    this.dpi = 120,
    super.key,
  });

  final TemplateSchema schema;
  final TemplateBindings bindings;
  final ColorPalette? paletteOverride;
  final String? textColorOverride;
  final ui.Image? photoImage;
  final ShapeKind? photoShapeOverride;
  final double? photoBorderWidthOverride;
  final Map<int, LayerOffset> layerOffsets;
  final List<CustomTextBox> customTextBoxes;
  final OrderLinkBarConfig orderLinkBar;
  final OrderLinkType? selectedOrderLinkType;
  final void Function(OrderLink link)? onTapOrderLink;
  final void Function(OrderLinkType? type)? onSelectOrderLink;
  final void Function(
    OrderLinkType type,
    double xFrac,
    double yFrac,
    double wFrac,
    double hFrac,
  )? onUpdateOrderLinkRect;
  final bool interactiveMove;
  final int? selectedLayerIndex;
  final String? selectedCustomBoxId;
  final void Function(int? layerIndex)? onSelectLayer;
  final void Function(String? boxId)? onSelectCustomBox;
  final void Function(int layerIndex, double dxFrac, double dyFrac)?
      onDragLayerDelta;
  final void Function(
    int layerIndex,
    double dxFrac,
    double dyFrac,
    double dwFrac,
    double dhFrac,
  )? onResizeLayerDelta;
  final void Function(String boxId, double dxFrac, double dyFrac)?
      onDragCustomBoxDelta;
  final void Function(String boxId, double sizeDelta)? onResizeCustomBoxDelta;
  final int dpi;

  @override
  Widget build(BuildContext context) {
    final RenderScene scene = SceneBuilder.build(
      schema: schema,
      bindings: bindings,
      measurer: const FlutterTextMeasurer(),
      paletteOverride: paletteOverride,
      textColorOverride: textColorOverride,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      layerOffsets: layerOffsets,
      emitImagePlaceholders: true,
      dpi: dpi,
    );
    final double aspect = scene.pixelSize.width / scene.pixelSize.height;

    return AspectRatio(
      aspectRatio: aspect,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size canvasSize = Size(
              constraints.maxWidth,
              constraints.maxHeight,
            );
            final double scaleX = canvasSize.width / scene.pixelSize.width;
            final double scaleY = canvasSize.height / scene.pixelSize.height;

            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                CustomPaint(
                  painter: _RenderScenePainter(
                    scene,
                    palette: paletteOverride ?? schema.colors,
                    photoImage: photoImage,
                    customTextBoxes: customTextBoxes,
                    orderLinkBar: orderLinkBar,
                    selectedLayerIndex: selectedLayerIndex,
                  ),
                  size: Size.infinite,
                ),
                if (interactiveMove) ...<Widget>[
                  for (final RenderCommand cmd in scene.commands)
                    if (cmd is DrawTextCommand || cmd is DrawImageCommand)
                      _buildInteractiveLayerBox(
                        cmd: cmd,
                        scaleX: scaleX,
                        scaleY: scaleY,
                        canvasSize: canvasSize,
                      ),
                  for (final CustomTextBox box in customTextBoxes)
                    _buildInteractiveCustomBox(
                      box: box,
                      canvasSize: canvasSize,
                    ),
                ],
                if (orderLinkBar.isNotEmpty)
                  for (int i = 0; i < orderLinkBar.links.length; i++)
                    _buildInteractiveOrderLinkBox(
                      index: i,
                      canvasSize: canvasSize,
                    ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildInteractiveOrderLinkBox({
    required int index,
    required Size canvasSize,
  }) {
    final OrderLink link = orderLinkBar.links[index];
    final Rect r = computeOrderLinkRect(canvasSize, orderLinkBar, index);
    final bool selected =
        interactiveMove && selectedOrderLinkType == link.type;

    void apply(double leftPx, double topPx, double wPx, double hPx) {
      if (canvasSize.width <= 0 || canvasSize.height <= 0) {
        return;
      }
      final double nw = wPx.clamp(36.0, canvasSize.width);
      final double nh = hPx.clamp(16.0, canvasSize.height * 0.45);
      final double nl =
          leftPx.clamp(0.0, (canvasSize.width - nw).clamp(0.0, canvasSize.width));
      final double nt =
          topPx.clamp(0.0, (canvasSize.height - nh).clamp(0.0, canvasSize.height));
      onUpdateOrderLinkRect?.call(
        link.type,
        nl / canvasSize.width,
        nt / canvasSize.height,
        nw / canvasSize.width,
        nh / canvasSize.height,
      );
    }

    return Positioned(
      left: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (interactiveMove) {
                  onSelectLayer?.call(null);
                  onSelectCustomBox?.call(null);
                  onSelectOrderLink?.call(link.type);
                } else {
                  onTapOrderLink?.call(link);
                }
              },
              onPanStart: interactiveMove
                  ? (_) {
                      onSelectLayer?.call(null);
                      onSelectCustomBox?.call(null);
                      onSelectOrderLink?.call(link.type);
                    }
                  : null,
              onPanUpdate: interactiveMove
                  ? (DragUpdateDetails d) => apply(
                        r.left + d.delta.dx,
                        r.top + d.delta.dy,
                        r.width,
                        r.height,
                      )
                  : null,
              child: Container(
                decoration: selected
                    ? BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFF38BDF8),
                          width: 1.8,
                        ),
                        borderRadius: BorderRadius.circular(r.height / 2),
                      )
                    : null,
              ),
            ),
          ),
          if (selected) ...<Widget>[
            Positioned(
              left: -10,
              top: -10,
              child: _ResizeHandleDot(
                color: const Color(0xFF0284C7),
                onDrag: (Offset d) => apply(
                  r.left + d.dx,
                  r.top + d.dy,
                  r.width - d.dx,
                  r.height - d.dy,
                ),
              ),
            ),
            Positioned(
              right: -10,
              top: -10,
              child: _ResizeHandleDot(
                color: const Color(0xFF0284C7),
                onDrag: (Offset d) => apply(
                  r.left,
                  r.top + d.dy,
                  r.width + d.dx,
                  r.height - d.dy,
                ),
              ),
            ),
            Positioned(
              left: -10,
              bottom: -10,
              child: _ResizeHandleDot(
                color: const Color(0xFF0284C7),
                onDrag: (Offset d) => apply(
                  r.left + d.dx,
                  r.top,
                  r.width - d.dx,
                  r.height + d.dy,
                ),
              ),
            ),
            Positioned(
              right: -10,
              bottom: -10,
              child: _ResizeHandleDot(
                color: const Color(0xFF0284C7),
                onDrag: (Offset d) => apply(
                  r.left,
                  r.top,
                  r.width + d.dx,
                  r.height + d.dy,
                ),
              ),
            ),
            Positioned(
              right: -9,
              top: (r.height / 2) - 10,
              child: _ResizeEdgeBar(
                vertical: true,
                color: const Color(0xFF0284C7),
                onDrag: (Offset d) => apply(
                  r.left,
                  r.top,
                  r.width + d.dx,
                  r.height,
                ),
              ),
            ),
            Positioned(
              bottom: -9,
              left: (r.width / 2) - 10,
              child: _ResizeEdgeBar(
                vertical: false,
                color: const Color(0xFF0284C7),
                onDrag: (Offset d) => apply(
                  r.left,
                  r.top,
                  r.width,
                  r.height + d.dy,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInteractiveLayerBox({
    required RenderCommand cmd,
    required double scaleX,
    required double scaleY,
    required Size canvasSize,
  }) {
    final bool selected = selectedLayerIndex == cmd.layerIndex;
    final double left = cmd.bounds.x * scaleX;
    final double top = cmd.bounds.y * scaleY;
    final double w = (cmd.bounds.width * scaleX).clamp(24.0, canvasSize.width);
    final double h = (cmd.bounds.height * scaleY).clamp(20.0, canvasSize.height);

    void resize(double dxPx, double dyPx, double dwPx, double dhPx) {
      if (canvasSize.width <= 0 || canvasSize.height <= 0) {
        return;
      }
      onResizeLayerDelta?.call(
        cmd.layerIndex,
        dxPx / canvasSize.width,
        dyPx / canvasSize.height,
        dwPx / canvasSize.width,
        dhPx / canvasSize.height,
      );
    }

    return Positioned(
      left: left,
      top: top,
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                onSelectCustomBox?.call(null);
                onSelectLayer?.call(cmd.layerIndex);
              },
              onPanStart: (_) {
                onSelectCustomBox?.call(null);
                onSelectLayer?.call(cmd.layerIndex);
              },
              onPanUpdate: (DragUpdateDetails d) {
                if (canvasSize.width > 0 && canvasSize.height > 0) {
                  onDragLayerDelta?.call(
                    cmd.layerIndex,
                    d.delta.dx / canvasSize.width,
                    d.delta.dy / canvasSize.height,
                  );
                }
              },
              child: Container(
                decoration: selected
                    ? BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFF818CF8),
                          width: 1.8,
                        ),
                        borderRadius: BorderRadius.circular(4),
                        color: const Color(0x146366F1),
                      )
                    : null,
              ),
            ),
          ),
          if (selected) ...<Widget>[
            // Top-left corner handle
            Positioned(
              left: -10,
              top: -10,
              child: _ResizeHandleDot(
                color: const Color(0xFF4338CA),
                onDrag: (Offset delta) =>
                    resize(delta.dx, delta.dy, -delta.dx, -delta.dy),
              ),
            ),
            // Top-right corner handle
            Positioned(
              right: -10,
              top: -10,
              child: _ResizeHandleDot(
                color: const Color(0xFF4338CA),
                onDrag: (Offset delta) =>
                    resize(0, delta.dy, delta.dx, -delta.dy),
              ),
            ),
            // Bottom-left corner handle
            Positioned(
              left: -10,
              bottom: -10,
              child: _ResizeHandleDot(
                color: const Color(0xFF4338CA),
                onDrag: (Offset delta) =>
                    resize(delta.dx, 0, -delta.dx, delta.dy),
              ),
            ),
            // Bottom-right corner handle
            Positioned(
              right: -10,
              bottom: -10,
              child: _ResizeHandleDot(
                color: const Color(0xFF4338CA),
                onDrag: (Offset delta) => resize(0, 0, delta.dx, delta.dy),
              ),
            ),
            // Right edge pill (squeeze / stretch width)
            Positioned(
              right: -9,
              top: (h / 2) - 10,
              child: _ResizeEdgeBar(
                vertical: true,
                color: const Color(0xFF4338CA),
                onDrag: (Offset delta) => resize(0, 0, delta.dx, 0),
              ),
            ),
            // Bottom edge pill (stretch / squeeze height)
            Positioned(
              bottom: -9,
              left: (w / 2) - 10,
              child: _ResizeEdgeBar(
                vertical: false,
                color: const Color(0xFF4338CA),
                onDrag: (Offset delta) => resize(0, 0, 0, delta.dy),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInteractiveCustomBox({
    required CustomTextBox box,
    required Size canvasSize,
  }) {
    final bool selected = selectedCustomBoxId == box.id;
    return Positioned(
      left: (box.x * canvasSize.width) - 56,
      top: (box.y * canvasSize.height) - 20,
      width: 112,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                onSelectLayer?.call(null);
                onSelectCustomBox?.call(box.id);
              },
              onPanStart: (_) {
                onSelectLayer?.call(null);
                onSelectCustomBox?.call(box.id);
              },
              onPanUpdate: (DragUpdateDetails d) {
                if (canvasSize.width > 0 && canvasSize.height > 0) {
                  onDragCustomBoxDelta?.call(
                    box.id,
                    d.delta.dx / canvasSize.width,
                    d.delta.dy / canvasSize.height,
                  );
                }
              },
              child: Container(
                decoration: selected
                    ? BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFFFACC15),
                          width: 1.8,
                        ),
                        borderRadius: BorderRadius.circular(4),
                        color: const Color(0x22FACC15),
                      )
                    : null,
              ),
            ),
          ),
          if (selected)
            Positioned(
              right: -10,
              bottom: -10,
              child: _ResizeHandleDot(
                color: const Color(0xFFFACC15),
                onDrag: (Offset delta) {
                  final double minSide = canvasSize.shortestSide <= 0
                      ? 200
                      : canvasSize.shortestSide;
                  final double fracDelta =
                      ((delta.dx + delta.dy) * 0.5) / minSide;
                  onResizeCustomBoxDelta?.call(box.id, fracDelta);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ResizeHandleDot extends StatelessWidget {
  const _ResizeHandleDot({
    required this.color,
    required this.onDrag,
  });

  final Color color;
  final void Function(Offset delta) onDrag;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (DragUpdateDetails d) => onDrag(d.delta),
      child: SizedBox(
        width: 20,
        height: 20,
        child: Center(
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResizeEdgeBar extends StatelessWidget {
  const _ResizeEdgeBar({
    required this.vertical,
    required this.color,
    required this.onDrag,
  });

  final bool vertical;
  final Color color;
  final void Function(Offset delta) onDrag;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (DragUpdateDetails d) => onDrag(d.delta),
      child: SizedBox(
        width: 20,
        height: 20,
        child: Center(
          child: Container(
            width: vertical ? 5 : 14,
            height: vertical ? 14 : 5,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: color, width: 1.5),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x44000000),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RenderScenePainter extends CustomPainter {
  const _RenderScenePainter(
    this.scene, {
    required this.palette,
    this.photoImage,
    this.customTextBoxes = const <CustomTextBox>[],
    this.orderLinkBar = const OrderLinkBarConfig(),
    this.selectedLayerIndex,
  });

  final RenderScene scene;
  final ColorPalette palette;
  final ui.Image? photoImage;
  final List<CustomTextBox> customTextBoxes;
  final OrderLinkBarConfig orderLinkBar;
  final int? selectedLayerIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / scene.pixelSize.width;
    final double scaleY = size.height / scene.pixelSize.height;
    canvas.save();
    canvas.scale(scaleX, scaleY);
    paintRenderScene(canvas, scene, photoImage: photoImage);
    canvas.restore();

    if (customTextBoxes.isNotEmpty) {
      paintCustomTextBoxes(canvas, size, customTextBoxes);
    }
    if (orderLinkBar.isNotEmpty) {
      paintOrderLinksBar(canvas, size, orderLinkBar, palette: palette);
    }
  }

  @override
  bool shouldRepaint(covariant _RenderScenePainter oldDelegate) {
    return oldDelegate.scene != scene ||
        oldDelegate.palette != palette ||
        oldDelegate.photoImage != photoImage ||
        oldDelegate.customTextBoxes != customTextBoxes ||
        oldDelegate.orderLinkBar != orderLinkBar ||
        oldDelegate.selectedLayerIndex != selectedLayerIndex;
  }
}
