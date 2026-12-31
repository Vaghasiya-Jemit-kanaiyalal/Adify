import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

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

/// Renders a validated pure-Dart [TemplateSchema] + [TemplateBindings] directly
/// onto a Flutter [Canvas] using `SceneBuilder` from `packages/renderer`.
class SceneCanvas extends StatelessWidget {
  const SceneCanvas({
    required this.schema,
    required this.bindings,
    this.paletteOverride,
    this.photoImage,
    this.dpi = 120,
    super.key,
  });

  final TemplateSchema schema;
  final TemplateBindings bindings;
  final ColorPalette? paletteOverride;
  final ui.Image? photoImage;
  final int dpi;

  @override
  Widget build(BuildContext context) {
    final RenderScene scene = SceneBuilder.build(
      schema: schema,
      bindings: bindings,
      measurer: const FlutterTextMeasurer(),
      paletteOverride: paletteOverride,
      dpi: dpi,
    );
    final double aspect = scene.pixelSize.width / scene.pixelSize.height;

    return AspectRatio(
      aspectRatio: aspect,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CustomPaint(
          painter: _RenderScenePainter(scene, photoImage: photoImage),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _RenderScenePainter extends CustomPainter {
  const _RenderScenePainter(this.scene, {this.photoImage});

  final RenderScene scene;
  final ui.Image? photoImage;

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / scene.pixelSize.width;
    final double scaleY = size.height / scene.pixelSize.height;

    canvas.save();
    canvas.scale(scaleX, scaleY);

    final Paint bgPaint = Paint()..color = _parseColor(scene.backgroundHex);
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        0,
        scene.pixelSize.width.toDouble(),
        scene.pixelSize.height.toDouble(),
      ),
      bgPaint,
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
          final Paint paint = Paint()..color = _parseColor(cmd.fillHex);
          if (cmd.cornerRadiusPx > 0) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect, Radius.circular(cmd.cornerRadiusPx)),
              paint,
            );
          } else {
            canvas.drawRect(rect, paint);
          }

        case DrawImageCommand():
          final ui.Image? img = photoImage;
          if (img != null) {
            final BoxFit fit =
                cmd.fit == ImageFit.cover ? BoxFit.cover : BoxFit.contain;
            final FittedSizes fitted = applyBoxFit(
              fit,
              Size(img.width.toDouble(), img.height.toDouble()),
              rect.size,
            );
            final Rect src = Alignment.center.inscribe(
              fitted.source,
              Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
            );
            final Rect dst = Alignment.center.inscribe(fitted.destination, rect);
            canvas.save();
            canvas.clipRect(rect);
            canvas.drawImageRect(img, src, dst, Paint());
            canvas.restore();
          } else {
            final Paint placeholder = Paint()..color = const Color(0xFF374151);
            canvas.drawRect(rect, placeholder);
            final Paint stripe = Paint()..color = const Color(0xFF4B5563);
            canvas.drawCircle(rect.center, rect.shortestSide * 0.22, stripe);
          }

        case DrawTextCommand():
          final TextPainter painter = TextPainter(
            text: TextSpan(
              text: cmd.text,
              style: TextStyle(
                color: _parseColor(cmd.colorHex),
                fontSize: cmd.fontSize,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
            textAlign: _mapAlign(cmd.align),
            textDirection: TextDirection.ltr,
            maxLines: cmd.maxLines,
            ellipsis: '…',
          )..layout(minWidth: rect.width, maxWidth: rect.width);

          final double dy = rect.top + ((rect.height - painter.height) / 2);
          painter.paint(canvas, Offset(rect.left, dy < rect.top ? rect.top : dy));
          painter.dispose();
      }
    }

    canvas.restore();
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

  @override
  bool shouldRepaint(covariant _RenderScenePainter oldDelegate) {
    return oldDelegate.scene != scene || oldDelegate.photoImage != photoImage;
  }
}
