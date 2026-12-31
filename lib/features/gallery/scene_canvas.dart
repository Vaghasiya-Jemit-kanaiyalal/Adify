import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../core/security/order_link_validator.dart';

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

/// Computes the normalized bottom strip height occupied by clickable order links.
const double kOrderLinkBarHeightFrac = 0.095;

/// Renders sleek pill button(s) (`Order on Swiggy`, `Order on Zomato`,
/// `Visit Website`) pinned along the bottom edge of a card/poster/story.
void paintOrderLinksBar(
  Canvas canvas,
  Size size,
  List<OrderLink> links,
) {
  if (links.isEmpty) {
    return;
  }
  final double barH = (size.height * kOrderLinkBarHeightFrac).clamp(24.0, 220.0);
  final Rect barRect = Rect.fromLTWH(0, size.height - barH, size.width, barH);
  canvas.drawRect(barRect, Paint()..color = const Color(0xD90F172A));

  final double padX = size.width * 0.04;
  final double gap = size.width * 0.025;
  final int count = links.length;
  final double availW = size.width - (padX * 2) - (gap * (count - 1));
  final double btnW = availW / count;
  final double btnH = barH * 0.68;
  final double topY = barRect.top + ((barH - btnH) / 2);
  final double fontSize = (btnH * 0.42).clamp(8.0, 44.0);

  for (int i = 0; i < count; i++) {
    final OrderLink link = links[i];
    final Rect btnRect = Rect.fromLTWH(
      padX + (i * (btnW + gap)),
      topY,
      btnW,
      btnH,
    );
    final RRect pill = RRect.fromRectAndRadius(
      btnRect,
      Radius.circular(btnH / 2),
    );
    canvas.drawRRect(pill, Paint()..color = Color(link.type.colorValue));

    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: '${link.type.label} ↗',
        style: TextStyle(
          color: const Color(0xFFFFFFFF),
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
      textAlign: TextAlign.center,
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: btnW - 10);
    tp.paint(
      canvas,
      Offset(
        btnRect.center.dx - (tp.width / 2),
        btnRect.center.dy - (tp.height / 2),
      ),
    );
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
    this.photoImage,
    this.photoShapeOverride,
    this.photoBorderWidthOverride,
    this.orderLinks = const <OrderLink>[],
    this.onTapOrderLink,
    this.dpi = 120,
    super.key,
  });

  final TemplateSchema schema;
  final TemplateBindings bindings;
  final ColorPalette? paletteOverride;
  final ui.Image? photoImage;
  final ShapeKind? photoShapeOverride;
  final double? photoBorderWidthOverride;
  final List<OrderLink> orderLinks;
  final void Function(OrderLink link)? onTapOrderLink;
  final int dpi;

  @override
  Widget build(BuildContext context) {
    final RenderScene scene = SceneBuilder.build(
      schema: schema,
      bindings: bindings,
      measurer: const FlutterTextMeasurer(),
      paletteOverride: paletteOverride,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      emitImagePlaceholders: true,
      dpi: dpi,
    );
    final double aspect = scene.pixelSize.width / scene.pixelSize.height;

    return AspectRatio(
      aspectRatio: aspect,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            CustomPaint(
              painter: _RenderScenePainter(
                scene,
                photoImage: photoImage,
                orderLinks: orderLinks,
              ),
              size: Size.infinite,
            ),
            if (orderLinks.isNotEmpty && onTapOrderLink != null)
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: kOrderLinkBarHeightFrac,
                  widthFactor: 1,
                  child: Row(
                    children: orderLinks
                        .map(
                          (OrderLink link) => Expanded(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => onTapOrderLink!(link),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RenderScenePainter extends CustomPainter {
  const _RenderScenePainter(
    this.scene, {
    this.photoImage,
    this.orderLinks = const <OrderLink>[],
  });

  final RenderScene scene;
  final ui.Image? photoImage;
  final List<OrderLink> orderLinks;

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / scene.pixelSize.width;
    final double scaleY = size.height / scene.pixelSize.height;
    canvas.save();
    canvas.scale(scaleX, scaleY);
    paintRenderScene(canvas, scene, photoImage: photoImage);
    canvas.restore();

    if (orderLinks.isNotEmpty) {
      paintOrderLinksBar(canvas, size, orderLinks);
    }
  }

  @override
  bool shouldRepaint(covariant _RenderScenePainter oldDelegate) {
    return oldDelegate.scene != scene ||
        oldDelegate.photoImage != photoImage ||
        oldDelegate.orderLinks != orderLinks;
  }
}
