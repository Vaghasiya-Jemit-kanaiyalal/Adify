import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../core/security/order_link_validator.dart';
import '../editor/custom_photo_box.dart';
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
    final bool isListBlock = maxLines >= 4;
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'NotoSans',
          fontFamilyFallback: const <String>[
            'NotoSansDevanagari',
            'NotoSansGujarati',
          ],
          fontSize: fontSize,
          fontWeight: isListBlock ? FontWeight.w600 : FontWeight.w700,
          height: isListBlock ? 1.48 : 1.15,
        ),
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
  Map<String, ui.Image> photoImages = const <String, ui.Image>{},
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
        final ui.Image? slotImage = photoImages[cmd.bind] ?? photoImage;
        if (slotImage != null && cmd.assetId.isNotEmpty) {
          final BoxFit fit =
              cmd.fit == ImageFit.cover ? BoxFit.cover : BoxFit.contain;
          final FittedSizes fitted = applyBoxFit(
            fit,
            Size(slotImage.width.toDouble(), slotImage.height.toDouble()),
            rect.size,
          );
          final Rect src = Alignment.center.inscribe(
            fitted.source,
            Offset.zero &
                Size(slotImage.width.toDouble(), slotImage.height.toDouble()),
          );
          final Rect dst = Alignment.center.inscribe(fitted.destination, rect);
          final PhotoTransform xform = cmd.photoTransform.clamped();
          if (!xform.isIdentity) {
            canvas.translate(
              rect.center.dx + (xform.offsetX * rect.width),
              rect.center.dy + (xform.offsetY * rect.height),
            );
            canvas.rotate(xform.rotationDeg * (math.pi / 180.0));
            canvas.scale(xform.zoom);
            canvas.translate(-rect.center.dx, -rect.center.dy);
          }
          canvas.drawImageRect(
            slotImage,
            src,
            dst,
            Paint()..filterQuality = FilterQuality.medium,
          );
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
              fontFamily: 'NotoSans',
              fontFamilyFallback: const <String>[
                'NotoSansDevanagari',
                'NotoSansGujarati',
              ],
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
}

/// Paints the subtle **`GO Poster`** text watermark strictly INSIDE
/// [safeArea] (the card's trim rect, inside any bleed margin so cropping edges
/// cannot strip it). Shown only on exports and the Export modal preview —
/// never on the live editing canvas.
void paintExportWatermark(
  Canvas canvas,
  Rect safeArea, {
  ui.Image? watermarkIcon,
  double opacity = 0.68,
}) {
  final double shortest =
      safeArea.width < safeArea.height ? safeArea.width : safeArea.height;
  if (shortest <= 0) {
    return;
  }
  final double safeAlpha = opacity.clamp(0.25, 0.85);
  // Scale cleanly across preview (small px) and 300 DPI print exports with no
  // oversized lower clamp so the badge stays compact and never overlaps copy.
  final double fontSize = (shortest * 0.025).clamp(4.5, 32.0);
  final double padH = fontSize * 0.46;
  final double padV = fontSize * 0.20;
  final double edgeInset = (shortest * 0.012).clamp(3.0, 22.0);

  final TextPainter tp = TextPainter(
    text: TextSpan(
      text: 'GO Poster',
      style: TextStyle(
        color: Color.fromRGBO(255, 255, 255, (safeAlpha + 0.16).clamp(0.0, 1.0)),
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.25,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  final double pillW = padH + tp.width + padH;
  final double pillH = tp.height + (padV * 2);
  final double maxLeft = safeArea.right - pillW;
  final double maxTop = safeArea.bottom - pillH;
  final double left = (safeArea.right - edgeInset - pillW)
      .clamp(safeArea.left, maxLeft < safeArea.left ? safeArea.left : maxLeft);
  final double top = (safeArea.bottom - edgeInset - pillH)
      .clamp(safeArea.top, maxTop < safeArea.top ? safeArea.top : maxTop);
  final RRect pill = RRect.fromRectAndRadius(
    Rect.fromLTWH(left, top, pillW, pillH),
    Radius.circular(pillH / 2),
  );

  canvas.drawRRect(
    pill,
    Paint()..color = Color.fromRGBO(15, 23, 42, safeAlpha * 0.62),
  );
  canvas.drawRRect(
    pill,
    Paint()
      ..color = Color.fromRGBO(255, 255, 255, safeAlpha * 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (fontSize * 0.06).clamp(0.7, 2.0),
  );

  tp.paint(
    canvas,
    Offset(
      left + padH,
      top + ((pillH - tp.height) / 2),
    ),
  );
  tp.dispose();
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
      (size.height * config.size.barHeightFrac).clamp(12.0, size.height * 0.40);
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
      ? (link.wFrac! * size.width).clamp(size.width * 0.08, size.width)
      : defaultBtnW;
  final double h = link.hFrac != null && link.hFrac!.isFinite
      ? (link.hFrac! * size.height).clamp(size.height * 0.03, size.height * 0.45)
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
      final String hex = palette?.accent ?? '#2563EB';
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
        (slotRect.height * config.size.fontFactor).clamp(4.0, 400.0);
    final Color accentColor = _resolveOrderLinkColor(link, config, palette);
    final String accentHex =
        '#${(accentColor.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

    if (config.style == OrderLinkStyle.text) {
      final RRect strip = RRect.fromRectAndRadius(
        slotRect,
        Radius.circular(slotRect.height * 0.35),
      );
      canvas.drawRRect(strip, Paint()..color = const Color(0xCC0F172A));
    } else if (config.shape == OrderLinkShape.oval) {
      canvas.drawOval(
        slotRect.shift(const Offset(0, 2)),
        Paint()
          ..color = const Color(0x44000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawOval(slotRect, Paint()..color = accentColor);
    } else {
      final double radius = switch (config.shape) {
        OrderLinkShape.pill => slotRect.height / 2,
        OrderLinkShape.rounded => slotRect.height * 0.24,
        OrderLinkShape.square => (slotRect.height * 0.08).clamp(1.0, 32.0),
        OrderLinkShape.oval => slotRect.height / 2,
      };
      final RRect shapeRect = RRect.fromRectAndRadius(
        slotRect,
        Radius.circular(radius),
      );
      canvas.drawRRect(
        shapeRect.shift(const Offset(0, 2)),
        Paint()
          ..color = const Color(0x44000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawRRect(shapeRect, Paint()..color = accentColor);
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
          fontFamily: 'NotoSans',
          fontFamilyFallback: const <String>[
            'NotoSansDevanagari',
            'NotoSansGujarati',
          ],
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
    )..layout(maxWidth: (slotRect.width * 0.92).clamp(8.0, size.width));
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

/// Renders user-added extra free-floating photo frames with their chosen shape,
/// border, and independent inside-shape zoom/tilt/pan transform.
void paintCustomPhotoBoxes(
  Canvas canvas,
  Size size,
  List<CustomPhotoBox> boxes,
  Map<String, ui.Image> photoImages,
  Map<String, PhotoTransform> photoTransforms,
) {
  if (boxes.isEmpty) {
    return;
  }
  for (final CustomPhotoBox box in boxes) {
    final double w = (box.w * size.width).clamp(16.0, size.width);
    final double h = (box.h * size.height).clamp(16.0, size.height);
    final Rect rect = Rect.fromCenter(
      center: Offset(box.x * size.width, box.y * size.height),
      width: w,
      height: h,
    );
    final Path clipPath = buildShapePath(
      rect,
      box.shape,
      cornerRadiusPx:
          box.shape == ShapeKind.rounded ? rect.shortestSide * 0.14 : 0,
    );
    canvas.save();
    canvas.clipPath(clipPath);
    final ui.Image? img = photoImages[box.id];
    if (img != null) {
      final FittedSizes fitted = applyBoxFit(
        BoxFit.cover,
        Size(img.width.toDouble(), img.height.toDouble()),
        rect.size,
      );
      final Rect src = Alignment.center.inscribe(
        fitted.source,
        Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
      );
      final Rect dst = Alignment.center.inscribe(fitted.destination, rect);
      final PhotoTransform xform =
          (photoTransforms[box.id] ?? PhotoTransform.identity).clamped();
      if (!xform.isIdentity) {
        canvas.translate(
          rect.center.dx + (xform.offsetX * rect.width),
          rect.center.dy + (xform.offsetY * rect.height),
        );
        canvas.rotate(xform.rotationDeg * (math.pi / 180.0));
        canvas.scale(xform.zoom);
        canvas.translate(-rect.center.dx, -rect.center.dy);
      }
      canvas.drawImageRect(
        img,
        src,
        dst,
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      _drawStyledPhotoPlaceholder(canvas, rect);
    }
    canvas.restore();
    if (box.borderWidthFrac > 0) {
      canvas.drawPath(
        clipPath,
        Paint()
          ..color = _parseColor(box.borderColorHex)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (box.borderWidthFrac * rect.shortestSide).clamp(0.8, 120.0),
      );
    }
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
    final double fontSize = (box.fontSizeFrac * minSide).clamp(2.0, 1200.0);
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: box.text,
        style: TextStyle(
          fontFamily: 'NotoSans',
          fontFamilyFallback: const <String>[
            'NotoSansDevanagari',
            'NotoSansGujarati',
          ],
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
    this.layerTextColors = const <int, String>{},
    this.photoImage,
    this.photoImages = const <String, ui.Image>{},
    this.photoShapeOverride,
    this.photoBorderWidthOverride,
    this.photoTransforms = const <String, PhotoTransform>{},
    this.layerOffsets = const <int, LayerOffset>{},
    this.customTextBoxes = const <CustomTextBox>[],
    this.customPhotoBoxes = const <CustomPhotoBox>[],
    this.orderLinkBar = const OrderLinkBarConfig(),
    this.selectedOrderLinkType,
    this.onTapOrderLink,
    this.onSelectOrderLink,
    this.onUpdateOrderLinkRect,
    this.onTapImageSlot,
    this.interactiveMove = false,
    this.suspendItemGestures = false,
    this.selectedLayerIndex,
    this.selectedCustomBoxId,
    this.selectedCustomPhotoId,
    this.onSelectLayer,
    this.onSelectCustomBox,
    this.onSelectCustomPhoto,
    this.onDragLayerDelta,
    this.onResizeLayerDelta,
    this.onDragCustomBoxDelta,
    this.onResizeCustomBoxDelta,
    this.onUpdateCustomPhotoRect,
    this.dpi = 120,
    super.key,
  });

  final TemplateSchema schema;
  final TemplateBindings bindings;
  final ColorPalette? paletteOverride;
  final String? textColorOverride;
  final Map<int, String> layerTextColors;
  final ui.Image? photoImage;
  final Map<String, ui.Image> photoImages;
  final ShapeKind? photoShapeOverride;
  final double? photoBorderWidthOverride;
  final Map<String, PhotoTransform> photoTransforms;
  final Map<int, LayerOffset> layerOffsets;
  final List<CustomTextBox> customTextBoxes;
  final List<CustomPhotoBox> customPhotoBoxes;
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
  final void Function(String bind)? onTapImageSlot;
  final bool interactiveMove;
  /// Set true automatically while 2+ fingers pinch/pan on the canvas so
  /// `InteractiveViewer` handles two-finger zoom smoothly everywhere.
  final bool suspendItemGestures;
  final int? selectedLayerIndex;
  final String? selectedCustomBoxId;
  final String? selectedCustomPhotoId;
  final void Function(int? layerIndex)? onSelectLayer;
  final void Function(String? boxId)? onSelectCustomBox;
  final void Function(String? photoId)? onSelectCustomPhoto;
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
  final void Function(
    String photoId,
    double xFrac,
    double yFrac,
    double wFrac,
    double hFrac,
  )? onUpdateCustomPhotoRect;
  final int dpi;

  @override
  Widget build(BuildContext context) {
    final RenderScene scene = SceneBuilder.build(
      schema: schema,
      bindings: bindings,
      measurer: const FlutterTextMeasurer(),
      paletteOverride: paletteOverride,
      textColorOverride: textColorOverride,
      layerTextColors: layerTextColors,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      photoTransforms: photoTransforms,
      layerOffsets: layerOffsets,
      emitImagePlaceholders: true,
      dpi: dpi,
    );
    final double aspect = scene.pixelSize.width / scene.pixelSize.height;

    return AspectRatio(
      aspectRatio: aspect,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Size canvasSize = Size(
            constraints.maxWidth,
            constraints.maxHeight,
          );
          final double scaleX = canvasSize.width / scene.pixelSize.width;
          final double scaleY = canvasSize.height / scene.pixelSize.height;

          return Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CustomPaint(
                  painter: _RenderScenePainter(
                    scene,
                    palette: paletteOverride ?? schema.colors,
                    photoImage: photoImage,
                    photoImages: photoImages,
                    photoTransforms: photoTransforms,
                    customPhotoBoxes: customPhotoBoxes,
                    customTextBoxes: customTextBoxes,
                    orderLinkBar: orderLinkBar,
                    selectedLayerIndex: selectedLayerIndex,
                  ),
                  size: Size.infinite,
                ),
              ),
              if (!interactiveMove && !suspendItemGestures && onTapImageSlot != null) ...<Widget>[
                for (final RenderCommand cmd in scene.commands)
                  if (cmd is DrawImageCommand)
                    Positioned(
                      left: cmd.bounds.x * scaleX,
                      top: cmd.bounds.y * scaleY,
                      width: (cmd.bounds.width * scaleX)
                          .clamp(24.0, canvasSize.width),
                      height: (cmd.bounds.height * scaleY)
                          .clamp(20.0, canvasSize.height),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTapImageSlot!(cmd.bind),
                      ),
                    ),
                for (final CustomPhotoBox box in customPhotoBoxes)
                  Positioned(
                    left: (box.x - (box.w / 2)) * canvasSize.width,
                    top: (box.y - (box.h / 2)) * canvasSize.height,
                    width: (box.w * canvasSize.width).clamp(24.0, canvasSize.width),
                    height: (box.h * canvasSize.height).clamp(24.0, canvasSize.height),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTapImageSlot!(box.id),
                    ),
                  ),
              ],
              if (interactiveMove && !suspendItemGestures) ...<Widget>[
                for (final RenderCommand cmd in scene.commands)
                  if (cmd is DrawTextCommand || cmd is DrawImageCommand)
                    _buildInteractiveLayerBox(
                      cmd: cmd,
                      scaleX: scaleX,
                      scaleY: scaleY,
                      canvasSize: canvasSize,
                    ),
                for (final CustomPhotoBox box in customPhotoBoxes)
                  _buildInteractiveCustomPhotoBox(
                    box: box,
                    canvasSize: canvasSize,
                  ),
                for (final CustomTextBox box in customTextBoxes)
                  _buildInteractiveCustomBox(
                    box: box,
                    canvasSize: canvasSize,
                  ),
              ],
              if (orderLinkBar.isNotEmpty && !suspendItemGestures)
                for (int i = 0; i < orderLinkBar.links.length; i++)
                  _buildInteractiveOrderLinkBox(
                    index: i,
                    canvasSize: canvasSize,
                  ),
            ],
          );
        },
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
    const double minW = 36.0;
    const double minH = 16.0;
    final double maxH = canvasSize.height * 0.45;
    // Pad the Positioned box so 100% of every corner dot and edge bar stays
    // inside RenderBox hit-test bounds (Stack clipBehavior only affects paint).
    const double pad = 12.0;

    void apply(double leftPx, double topPx, double wPx, double hPx) {
      if (canvasSize.width <= 0 || canvasSize.height <= 0) {
        return;
      }
      final double nw = wPx.clamp(minW, canvasSize.width);
      final double nh = hPx.clamp(minH, maxH);
      final double nl = leftPx.clamp(
        0.0,
        (canvasSize.width - nw).clamp(0.0, sizeMax(canvasSize.width)),
      );
      final double nt = topPx.clamp(
        0.0,
        (canvasSize.height - nh).clamp(0.0, sizeMax(canvasSize.height)),
      );
      onUpdateOrderLinkRect?.call(
        link.type,
        nl / canvasSize.width,
        nt / canvasSize.height,
        nw / canvasSize.width,
        nh / canvasSize.height,
      );
    }

    // Canva-style uniform proportional scale via diagonal projection from any
    // of the 4 round corner dots (scales button & text together smoothly with
    // zero narrowing or aspect jump).
    void scaleFromCorner({
      required Offset delta,
      required bool anchorRight,
      required bool anchorBottom,
    }) {
      final double diagSq = (r.width * r.width) + (r.height * r.height);
      if (diagSq <= 0 || r.height <= 0) {
        return;
      }
      final double signedDx = anchorRight ? -delta.dx : delta.dx;
      final double signedDy = anchorBottom ? -delta.dy : delta.dy;
      final double rawScale =
          1.0 + ((signedDx * r.width) + (signedDy * r.height)) / diagSq;
      final double minScale = math.max(minW / r.width, minH / r.height);
      final double maxScale =
          math.min(canvasSize.width / r.width, maxH / r.height);
      final double clampedScale = maxScale >= minScale
          ? rawScale.clamp(minScale, maxScale)
          : rawScale.clamp(0.5, 2.0);
      final double newW = r.width * clampedScale;
      final double newH = r.height * clampedScale;
      final double newLeft = anchorRight ? (r.right - newW) : r.left;
      final double newTop = anchorBottom ? (r.bottom - newH) : r.top;
      apply(newLeft, newTop, newW, newH);
    }

    final bool showSidePills = r.height >= 20;
    final bool showTopBottomPills = r.width >= 48;
    final double sideBarLen = r.height < 30 ? 8.0 : 12.0;
    final double horizBarLen = r.width < 72 ? 10.0 : 14.0;

    return Positioned(
      left: r.left - pad,
      top: r.top - pad,
      width: r.width + (pad * 2),
      height: r.height + (pad * 2),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            left: pad,
            top: pad,
            width: r.width,
            height: r.height,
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
                          color: const Color(0xFF0EA5E9),
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      )
                    : null,
              ),
            ),
          ),
          if (selected) ...<Widget>[
            // 4 round corners: uniform proportional scale (button + text together)
            Positioned(
              left: pad - 10,
              top: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF0284C7),
                onDrag: (Offset d) => scaleFromCorner(
                  delta: d,
                  anchorRight: true,
                  anchorBottom: true,
                ),
              ),
            ),
            Positioned(
              right: pad - 10,
              top: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF0284C7),
                onDrag: (Offset d) => scaleFromCorner(
                  delta: d,
                  anchorRight: false,
                  anchorBottom: true,
                ),
              ),
            ),
            Positioned(
              left: pad - 10,
              bottom: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF0284C7),
                onDrag: (Offset d) => scaleFromCorner(
                  delta: d,
                  anchorRight: true,
                  anchorBottom: false,
                ),
              ),
            ),
            Positioned(
              right: pad - 10,
              bottom: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF0284C7),
                onDrag: (Offset d) => scaleFromCorner(
                  delta: d,
                  anchorRight: false,
                  anchorBottom: false,
                ),
              ),
            ),
            // Left / Right middle bars: narrow or widen box width only
            if (showSidePills) ...<Widget>[
              Positioned(
                left: pad - 10,
                top: pad + (r.height / 2) - 10,
                child: _ResizeEdgeBar(
                  vertical: true,
                  length: sideBarLen,
                  color: const Color(0xFF0284C7),
                  onDrag: (Offset d) => apply(
                    r.left + d.dx,
                    r.top,
                    r.width - d.dx,
                    r.height,
                  ),
                ),
              ),
              Positioned(
                right: pad - 10,
                top: pad + (r.height / 2) - 10,
                child: _ResizeEdgeBar(
                  vertical: true,
                  length: sideBarLen,
                  color: const Color(0xFF0284C7),
                  onDrag: (Offset d) => apply(
                    r.left,
                    r.top,
                    r.width + d.dx,
                    r.height,
                  ),
                ),
              ),
            ],
            // Top / Bottom middle bars: adjust height only
            if (showTopBottomPills) ...<Widget>[
              Positioned(
                top: pad - 10,
                left: pad + (r.width / 2) - 10,
                child: _ResizeEdgeBar(
                  vertical: false,
                  length: horizBarLen,
                  color: const Color(0xFF0284C7),
                  onDrag: (Offset d) => apply(
                    r.left,
                    r.top + d.dy,
                    r.width,
                    r.height - d.dy,
                  ),
                ),
              ),
              Positioned(
                bottom: pad - 10,
                left: pad + (r.width / 2) - 10,
                child: _ResizeEdgeBar(
                  vertical: false,
                  length: horizBarLen,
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
        ],
      ),
    );
  }

  double sizeMax(double v) => v > 0 ? v : 1.0;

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
    const double pad = 12.0;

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

    // Proportional Canva-style scaling for template text & photo corners via
    // diagonal projection so wide headings and square photos both scale smoothly.
    void scaleLayerFromCorner({
      required Offset delta,
      required bool anchorRight,
      required bool anchorBottom,
    }) {
      final double diagSq = (w * w) + (h * h);
      if (diagSq <= 0 || h <= 0) {
        return;
      }
      final double signedDx = anchorRight ? -delta.dx : delta.dx;
      final double signedDy = anchorBottom ? -delta.dy : delta.dy;
      final double rawScale = 1.0 + ((signedDx * w) + (signedDy * h)) / diagSq;
      final double minW = 24.0;
      final double minH = 20.0;
      final double minScale = math.max(minW / w, minH / h);
      final double maxScale = math.min(
        (canvasSize.width * 1.4) / w,
        (canvasSize.height * 1.4) / h,
      );
      final double clampedScale = maxScale >= minScale
          ? rawScale.clamp(minScale, maxScale)
          : rawScale.clamp(0.5, 2.0);
      final double dwPx = w * (clampedScale - 1.0);
      final double dhPx = h * (clampedScale - 1.0);
      resize(
        anchorRight ? -dwPx : 0,
        anchorBottom ? -dhPx : 0,
        dwPx,
        dhPx,
      );
    }

    final bool showSidePills = h >= 20;
    final bool showTopBottomPills = w >= 40;
    final double sideBarLen = h < 30 ? 8.0 : 12.0;
    final double horizBarLen = w < 64 ? 10.0 : 14.0;

    return Positioned(
      left: left - pad,
      top: top - pad,
      width: w + (pad * 2),
      height: h + (pad * 2),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            left: pad,
            top: pad,
            width: w,
            height: h,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                onSelectOrderLink?.call(null);
                onSelectCustomBox?.call(null);
                onSelectLayer?.call(cmd.layerIndex);
                if (cmd is DrawImageCommand && onTapImageSlot != null) {
                  onTapImageSlot!(cmd.bind);
                }
              },
              onDoubleTap: cmd is DrawImageCommand && onTapImageSlot != null
                  ? () => onTapImageSlot!(cmd.bind)
                  : null,
              onPanStart: (_) {
                onSelectOrderLink?.call(null);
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
                          color: const Color(0xFF60A5FA),
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(2),
                        color: const Color(0x142563EB),
                      )
                    : null,
              ),
            ),
          ),
          if (selected) ...<Widget>[
            // 4 round corners: uniform proportional scale
            Positioned(
              left: pad - 10,
              top: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF2563EB),
                onDrag: (Offset delta) => scaleLayerFromCorner(
                  delta: delta,
                  anchorRight: true,
                  anchorBottom: true,
                ),
              ),
            ),
            Positioned(
              right: pad - 10,
              top: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF2563EB),
                onDrag: (Offset delta) => scaleLayerFromCorner(
                  delta: delta,
                  anchorRight: false,
                  anchorBottom: true,
                ),
              ),
            ),
            Positioned(
              left: pad - 10,
              bottom: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF2563EB),
                onDrag: (Offset delta) => scaleLayerFromCorner(
                  delta: delta,
                  anchorRight: true,
                  anchorBottom: false,
                ),
              ),
            ),
            Positioned(
              right: pad - 10,
              bottom: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF2563EB),
                onDrag: (Offset delta) => scaleLayerFromCorner(
                  delta: delta,
                  anchorRight: false,
                  anchorBottom: false,
                ),
              ),
            ),
            // Left / Right middle bars: narrow or widen text/frame box width only
            if (showSidePills) ...<Widget>[
              Positioned(
                left: pad - 10,
                top: pad + (h / 2) - 10,
                child: _ResizeEdgeBar(
                  vertical: true,
                  length: sideBarLen,
                  color: const Color(0xFF2563EB),
                  onDrag: (Offset delta) => resize(delta.dx, 0, -delta.dx, 0),
                ),
              ),
              Positioned(
                right: pad - 10,
                top: pad + (h / 2) - 10,
                child: _ResizeEdgeBar(
                  vertical: true,
                  length: sideBarLen,
                  color: const Color(0xFF2563EB),
                  onDrag: (Offset delta) => resize(0, 0, delta.dx, 0),
                ),
              ),
            ],
            // Top / Bottom middle bars: adjust vertical box height only
            if (showTopBottomPills) ...<Widget>[
              Positioned(
                top: pad - 10,
                left: pad + (w / 2) - 10,
                child: _ResizeEdgeBar(
                  vertical: false,
                  length: horizBarLen,
                  color: const Color(0xFF2563EB),
                  onDrag: (Offset delta) => resize(0, delta.dy, 0, -delta.dy),
                ),
              ),
              Positioned(
                bottom: pad - 10,
                left: pad + (w / 2) - 10,
                child: _ResizeEdgeBar(
                  vertical: false,
                  length: horizBarLen,
                  color: const Color(0xFF2563EB),
                  onDrag: (Offset delta) => resize(0, 0, 0, delta.dy),
                ),
              ),
            ],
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
    const double pad = 12.0;
    const double bw = 112.0;
    const double bh = 40.0;
    return Positioned(
      left: (box.x * canvasSize.width) - (bw / 2) - pad,
      top: (box.y * canvasSize.height) - (bh / 2) - pad,
      width: bw + (pad * 2),
      height: bh + (pad * 2),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            left: pad,
            top: pad,
            width: bw,
            height: bh,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                onSelectOrderLink?.call(null);
                onSelectLayer?.call(null);
                onSelectCustomBox?.call(box.id);
              },
              onPanStart: (_) {
                onSelectOrderLink?.call(null);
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
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(2),
                        color: const Color(0x22FACC15),
                      )
                    : null,
              ),
            ),
          ),
          if (selected) ...<Widget>[
            Positioned(
              left: pad - 10,
              top: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFFFACC15),
                onDrag: (Offset d) {
                  final double minSide = canvasSize.shortestSide <= 0
                      ? 200
                      : canvasSize.shortestSide;
                  final double fracDelta = ((-d.dx - d.dy) * 0.5) / minSide;
                  onResizeCustomBoxDelta?.call(box.id, fracDelta);
                },
              ),
            ),
            Positioned(
              right: pad - 10,
              top: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFFFACC15),
                onDrag: (Offset d) {
                  final double minSide = canvasSize.shortestSide <= 0
                      ? 200
                      : canvasSize.shortestSide;
                  final double fracDelta = ((d.dx - d.dy) * 0.5) / minSide;
                  onResizeCustomBoxDelta?.call(box.id, fracDelta);
                },
              ),
            ),
            Positioned(
              left: pad - 10,
              bottom: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFFFACC15),
                onDrag: (Offset d) {
                  final double minSide = canvasSize.shortestSide <= 0
                      ? 200
                      : canvasSize.shortestSide;
                  final double fracDelta = ((-d.dx + d.dy) * 0.5) / minSide;
                  onResizeCustomBoxDelta?.call(box.id, fracDelta);
                },
              ),
            ),
            Positioned(
              right: pad - 10,
              bottom: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFFFACC15),
                onDrag: (Offset d) {
                  final double minSide = canvasSize.shortestSide <= 0
                      ? 200
                      : canvasSize.shortestSide;
                  final double fracDelta = ((d.dx + d.dy) * 0.5) / minSide;
                  onResizeCustomBoxDelta?.call(box.id, fracDelta);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
  Widget _buildInteractiveCustomPhotoBox({
    required CustomPhotoBox box,
    required Size canvasSize,
  }) {
    final bool selected = selectedCustomPhotoId == box.id;
    final double w = (box.w * canvasSize.width).clamp(24.0, canvasSize.width);
    final double h = (box.h * canvasSize.height).clamp(24.0, canvasSize.height);
    final double left = (box.x * canvasSize.width) - (w / 2);
    final double top = (box.y * canvasSize.height) - (h / 2);
    const double pad = 12.0;

    void applyRect(double newLeft, double newTop, double newW, double newH) {
      final double minW = canvasSize.width * 0.08;
      final double minH = canvasSize.height * 0.08;
      final double cw = newW.clamp(minW, canvasSize.width * 0.95);
      final double ch = newH.clamp(minH, canvasSize.height * 0.95);
      final double cx = ((newLeft + (cw / 2)) / canvasSize.width).clamp(0.04, 0.96);
      final double cy = ((newTop + (ch / 2)) / canvasSize.height).clamp(0.04, 0.96);
      onUpdateCustomPhotoRect?.call(
        box.id,
        cx,
        cy,
        cw / canvasSize.width,
        ch / canvasSize.height,
      );
    }

    void scaleFromCorner({
      required Offset delta,
      required bool anchorRight,
      required bool anchorBottom,
    }) {
      final double diagSq = (w * w) + (h * h);
      if (diagSq <= 0) {
        return;
      }
      final double sx = anchorRight ? -delta.dx : delta.dx;
      final double sy = anchorBottom ? -delta.dy : delta.dy;
      final double scale = (1.0 + ((sx * w) + (sy * h)) / diagSq).clamp(0.5, 2.0);
      final double nw = w * scale;
      final double nh = h * scale;
      final double nl = anchorRight ? (left + w - nw) : left;
      final double nt = anchorBottom ? (top + h - nh) : top;
      applyRect(nl, nt, nw, nh);
    }

    return Positioned(
      left: left - pad,
      top: top - pad,
      width: w + (pad * 2),
      height: h + (pad * 2),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            left: pad,
            top: pad,
            width: w,
            height: h,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                onSelectLayer?.call(null);
                onSelectCustomBox?.call(null);
                onSelectOrderLink?.call(null);
                onSelectCustomPhoto?.call(box.id);
              },
              onPanStart: (_) {
                onSelectLayer?.call(null);
                onSelectCustomBox?.call(null);
                onSelectOrderLink?.call(null);
                onSelectCustomPhoto?.call(box.id);
              },
              onPanUpdate: (DragUpdateDetails d) =>
                  applyRect(left + d.delta.dx, top + d.delta.dy, w, h),
              child: Container(
                decoration: selected
                    ? BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFF4F46E5),
                          width: 1.6,
                        ),
                      )
                    : null,
              ),
            ),
          ),
          if (selected) ...<Widget>[
            Positioned(
              left: pad - 10,
              top: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF4F46E5),
                onDrag: (Offset d) => scaleFromCorner(
                  delta: d,
                  anchorRight: true,
                  anchorBottom: true,
                ),
              ),
            ),
            Positioned(
              right: pad - 10,
              top: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF4F46E5),
                onDrag: (Offset d) => scaleFromCorner(
                  delta: d,
                  anchorRight: false,
                  anchorBottom: true,
                ),
              ),
            ),
            Positioned(
              left: pad - 10,
              bottom: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF4F46E5),
                onDrag: (Offset d) => scaleFromCorner(
                  delta: d,
                  anchorRight: true,
                  anchorBottom: false,
                ),
              ),
            ),
            Positioned(
              right: pad - 10,
              bottom: pad - 10,
              child: _ResizeHandleDot(
                color: const Color(0xFF4F46E5),
                onDrag: (Offset d) => scaleFromCorner(
                  delta: d,
                  anchorRight: false,
                  anchorBottom: false,
                ),
              ),
            ),
            Positioned(
              left: pad + (w / 2) - 10,
              top: pad - 10,
              child: _ResizeEdgeBar(
                vertical: false,
                color: const Color(0xFF4F46E5),
                onDrag: (Offset d) =>
                    applyRect(left, top + d.dy, w, h - d.dy),
              ),
            ),
            Positioned(
              left: pad + (w / 2) - 10,
              bottom: pad - 10,
              child: _ResizeEdgeBar(
                vertical: false,
                color: const Color(0xFF4F46E5),
                onDrag: (Offset d) =>
                    applyRect(left, top, w, h + d.dy),
              ),
            ),
            Positioned(
              left: pad - 10,
              top: pad + (h / 2) - 10,
              child: _ResizeEdgeBar(
                vertical: true,
                color: const Color(0xFF4F46E5),
                onDrag: (Offset d) =>
                    applyRect(left + d.dx, top, w - d.dx, h),
              ),
            ),
            Positioned(
              right: pad - 10,
              top: pad + (h / 2) - 10,
              child: _ResizeEdgeBar(
                vertical: true,
                color: const Color(0xFF4F46E5),
                onDrag: (Offset d) =>
                    applyRect(left, top, w + d.dx, h),
              ),
            ),
          ],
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
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 1.5),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 2.5,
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
    this.length = 12.0,
  });

  final bool vertical;
  final Color color;
  final double length;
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
            width: vertical ? 4 : length,
            height: vertical ? length : 4,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: color, width: 1.4),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x44000000),
                  blurRadius: 2.5,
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
    this.photoImages = const <String, ui.Image>{},
    this.photoTransforms = const <String, PhotoTransform>{},
    this.customPhotoBoxes = const <CustomPhotoBox>[],
    this.customTextBoxes = const <CustomTextBox>[],
    this.orderLinkBar = const OrderLinkBarConfig(),
    this.selectedLayerIndex,
  });

  final RenderScene scene;
  final ColorPalette palette;
  final ui.Image? photoImage;
  final Map<String, ui.Image> photoImages;
  final Map<String, PhotoTransform> photoTransforms;
  final List<CustomPhotoBox> customPhotoBoxes;
  final List<CustomTextBox> customTextBoxes;
  final OrderLinkBarConfig orderLinkBar;
  final int? selectedLayerIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / scene.pixelSize.width;
    final double scaleY = size.height / scene.pixelSize.height;
    canvas.save();
    canvas.scale(scaleX, scaleY);
    paintRenderScene(
      canvas,
      scene,
      photoImage: photoImage,
      photoImages: photoImages,
    );
    canvas.restore();

    if (customPhotoBoxes.isNotEmpty) {
      paintCustomPhotoBoxes(
        canvas,
        size,
        customPhotoBoxes,
        photoImages,
        photoTransforms,
      );
    }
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
        oldDelegate.photoImages != photoImages ||
        oldDelegate.photoTransforms != photoTransforms ||
        oldDelegate.customPhotoBoxes != customPhotoBoxes ||
        oldDelegate.customTextBoxes != customTextBoxes ||
        oldDelegate.orderLinkBar != orderLinkBar ||
        oldDelegate.selectedLayerIndex != selectedLayerIndex;
  }
}
