import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../core/security/order_link_validator.dart';
import '../editor/custom_photo_box.dart';
import '../editor/custom_textbox.dart';
import '../gallery/scene_canvas.dart';

enum MockupLayout {
  stackedPair('Stacked Pair'),
  angledDuo('Angled Duo'),
  singleHero('Single Studio');

  const MockupLayout(this.label);
  final String label;
}

enum MockupBackdrop {
  studioPaper('Studio Paper'),
  darkSlateWood('Dark Wood'),
  warmMarble('Warm Marble'),
  indigoVelvet('Indigo Glow');

  const MockupBackdrop(this.label);
  final String label;
}

/// Builds a companion Front/Back card scene strictly from the user's palette
/// and bindings so 2-card flat-lay mockups look complete with zero extra setup.
RenderScene buildCompanionFrontScene({
  required TemplateSchema schema,
  required TemplateBindings bindings,
  ColorPalette? paletteOverride,
  String? textColorOverride,
  ShapeKind? photoShapeOverride,
  double? photoBorderWidthOverride,
  int dpi = 180,
}) {
  final ColorPalette palette = paletteOverride ?? schema.colors;
  final ShapeKind effectiveShape = photoShapeOverride ?? ShapeKind.circle;
  final double borderFrac = photoBorderWidthOverride ?? 0.04;

  final bool isPortrait = schema.size.h >= schema.size.w;
  final TemplateSchema companionSchema = TemplateSchema(
    schemaVersion: 1,
    size: schema.size,
    colors: palette,
    layers: isPortrait
        ? <TemplateLayer>[
            const RectLayer(
              box: FractionalBox(x: -0.05, y: -0.05, w: 1.10, h: 1.10),
              fill: r'$primary',
            ),
            const RectLayer(
              box: FractionalBox(x: -0.10, y: 0.56, w: 1.25, h: 0.14),
              fill: r'$accent',
              rotationDeg: -8,
            ),
            ImageLayer(
              box: const FractionalBox(x: 0.16, y: 0.12, w: 0.68, h: 0.42),
              bind: 'photo',
              fit: ImageFit.cover,
              shape: effectiveShape,
              borderColor: r'$accent',
              borderWidth: borderFrac,
            ),
            const TextLayer(
              box: FractionalBox(x: 0.08, y: 0.66, w: 0.84, h: 0.14),
              bind: 'business.name',
              color: r'$primaryText',
              font: 'Baloo',
              maxLines: 2,
              autoFit: true,
              align: TextAlignMode.center,
              minFontSize: 24,
              maxFontSize: 96,
              fallbackText: 'Spice Bite',
            ),
            const TextLayer(
              box: FractionalBox(x: 0.10, y: 0.81, w: 0.80, h: 0.08),
              bind: 'business.tagline',
              color: r'$accent',
              font: 'NotoSans',
              maxLines: 1,
              autoFit: true,
              align: TextAlignMode.center,
              minFontSize: 16,
              maxFontSize: 48,
              fallbackText: 'Fresh & Hot',
            ),
          ]
        : <TemplateLayer>[
            const RectLayer(
              box: FractionalBox(x: -0.08, y: -0.08, w: 1.16, h: 1.16),
              fill: r'$primary',
            ),
            const RectLayer(
              box: FractionalBox(x: -0.12, y: -0.18, w: 0.64, h: 1.38),
              fill: r'$accent',
              rotationDeg: 14,
            ),
            ImageLayer(
              box: const FractionalBox(x: 0.05, y: 0.11, w: 0.44, h: 0.78),
              bind: 'photo',
              fit: ImageFit.cover,
              shape: effectiveShape,
              borderColor: '#FFFFFF',
              borderWidth: borderFrac > 0 ? borderFrac : 0.04,
            ),
            const RectLayer(
              box: FractionalBox(x: 0.56, y: 0.22, w: 0.16, h: 0.045),
              fill: r'$accent',
              cornerRadius: 0.5,
            ),
            const TextLayer(
              box: FractionalBox(x: 0.56, y: 0.30, w: 0.38, h: 0.30),
              bind: 'business.name',
              color: r'$primaryText',
              font: 'Baloo',
              maxLines: 2,
              autoFit: true,
              align: TextAlignMode.left,
              minFontSize: 20,
              maxFontSize: 72,
              fallbackText: 'Spice Bite',
            ),
            const TextLayer(
              box: FractionalBox(x: 0.56, y: 0.62, w: 0.38, h: 0.13),
              bind: 'business.tagline',
              color: r'$accent',
              font: 'NotoSans',
              maxLines: 1,
              autoFit: true,
              align: TextAlignMode.left,
              minFontSize: 12,
              maxFontSize: 30,
              fallbackText: 'Fresh & Hot',
            ),
          ],
  );

  return SceneBuilder.build(
    schema: companionSchema,
    bindings: bindings,
    measurer: const FlutterTextMeasurer(),
    paletteOverride: palette,
    textColorOverride: textColorOverride,
    emitImagePlaceholders: true,
    dpi: dpi,
  );
}

/// Renders an original studio flat-lay presentation containing either 1 or 2
/// cards resting on a procedural background with realistic layered shadows.
void paintMockupCanvas({
  required Canvas canvas,
  required Size size,
  required RenderScene frontScene,
  required RenderScene backScene,
  required MockupLayout layout,
  required MockupBackdrop backdrop,
  ColorPalette? linkPalette,
  List<CustomPhotoBox> customPhotoBoxes = const <CustomPhotoBox>[],
  List<CustomTextBox> customTextBoxes = const <CustomTextBox>[],
  Map<String, PhotoTransform> photoTransforms = const <String, PhotoTransform>{},
  OrderLinkBarConfig orderLinkBar = const OrderLinkBarConfig(),
  ui.Image? photoImage,
  Map<String, ui.Image> photoImages = const <String, ui.Image>{},
  ui.Image? watermarkIcon,
  bool applyWatermark = false,
}) {
  _paintProceduralBackdrop(canvas, size, backdrop);

  final double cardAspect =
      backScene.pixelSize.width / backScene.pixelSize.height;

  switch (layout) {
    case MockupLayout.singleHero:
      final Rect cardRect = _fitCenteredRect(
        bounds: Rect.fromLTWH(
          size.width * 0.10,
          size.height * 0.10,
          size.width * 0.80,
          size.height * 0.80,
        ),
        aspect: cardAspect,
      );
      _drawElevatedCard(
        canvas: canvas,
        rect: cardRect,
        scene: backScene,
        photoImage: photoImage,
        photoImages: photoImages,
        linkPalette: linkPalette,
        customPhotoBoxes: customPhotoBoxes,
        customTextBoxes: customTextBoxes,
        photoTransforms: photoTransforms,
        orderLinkBar: orderLinkBar,
        angleDeg: 0,
        cornerFrac: 0.045,
        shadowDarkness: backdrop == MockupBackdrop.darkSlateWood ? 0.62 : 0.28,
        watermarkIcon: watermarkIcon,
        applyWatermark: applyWatermark,
      );

    case MockupLayout.stackedPair:
      final Rect topBounds = Rect.fromLTWH(
        size.width * 0.14,
        size.height * 0.08,
        size.width * 0.72,
        size.height * 0.39,
      );
      final Rect bottomBounds = Rect.fromLTWH(
        size.width * 0.14,
        size.height * 0.52,
        size.width * 0.72,
        size.height * 0.39,
      );
      final Rect topRect = _fitCenteredRect(bounds: topBounds, aspect: cardAspect);
      final Rect botRect = _fitCenteredRect(bounds: bottomBounds, aspect: cardAspect);
      final double darkness =
          backdrop == MockupBackdrop.darkSlateWood ? 0.60 : 0.26;
      _drawElevatedCard(
        canvas: canvas,
        rect: topRect,
        scene: frontScene,
        photoImage: photoImage,
        photoImages: photoImages,
        angleDeg: 0,
        cornerFrac: 0.055,
        shadowDarkness: darkness,
        applyWatermark: false,
      );
      _drawElevatedCard(
        canvas: canvas,
        rect: botRect,
        scene: backScene,
        photoImage: photoImage,
        photoImages: photoImages,
        linkPalette: linkPalette,
        customPhotoBoxes: customPhotoBoxes,
        customTextBoxes: customTextBoxes,
        photoTransforms: photoTransforms,
        orderLinkBar: orderLinkBar,
        angleDeg: 0,
        cornerFrac: 0.055,
        shadowDarkness: darkness,
        watermarkIcon: watermarkIcon,
        applyWatermark: applyWatermark,
      );

    case MockupLayout.angledDuo:
      final double darkness =
          backdrop == MockupBackdrop.darkSlateWood ||
                  backdrop == MockupBackdrop.indigoVelvet
              ? 0.68
              : 0.32;
      final Rect frontBounds = Rect.fromLTWH(
        size.width * 0.05,
        size.height * 0.09,
        size.width * 0.60,
        size.height * 0.48,
      );
      final Rect backBounds = Rect.fromLTWH(
        size.width * 0.31,
        size.height * 0.41,
        size.width * 0.62,
        size.height * 0.50,
      );
      final Rect frontRect = _fitCenteredRect(
        bounds: frontBounds,
        aspect: cardAspect,
      );
      final Rect backRect = _fitCenteredRect(
        bounds: backBounds,
        aspect: cardAspect,
      );
      _drawElevatedCard(
        canvas: canvas,
        rect: frontRect,
        scene: frontScene,
        photoImage: photoImage,
        photoImages: photoImages,
        angleDeg: -14,
        cornerFrac: 0.055,
        shadowDarkness: darkness,
        applyWatermark: false,
      );
      _drawElevatedCard(
        canvas: canvas,
        rect: backRect,
        scene: backScene,
        photoImage: photoImage,
        photoImages: photoImages,
        linkPalette: linkPalette,
        customPhotoBoxes: customPhotoBoxes,
        customTextBoxes: customTextBoxes,
        photoTransforms: photoTransforms,
        orderLinkBar: orderLinkBar,
        angleDeg: -14,
        cornerFrac: 0.055,
        shadowDarkness: darkness,
        watermarkIcon: watermarkIcon,
        applyWatermark: applyWatermark,
      );
  }
}

Rect _fitCenteredRect({required Rect bounds, required double aspect}) {
  double w = bounds.width;
  double h = w / aspect;
  if (h > bounds.height) {
    h = bounds.height;
    w = h * aspect;
  }
  return Rect.fromCenter(center: bounds.center, width: w, height: h);
}

void _drawElevatedCard({
  required Canvas canvas,
  required Rect rect,
  required RenderScene scene,
  required ui.Image? photoImage,
  Map<String, ui.Image> photoImages = const <String, ui.Image>{},
  ColorPalette? linkPalette,
  List<CustomPhotoBox> customPhotoBoxes = const <CustomPhotoBox>[],
  List<CustomTextBox> customTextBoxes = const <CustomTextBox>[],
  Map<String, PhotoTransform> photoTransforms = const <String, PhotoTransform>{},
  OrderLinkBarConfig orderLinkBar = const OrderLinkBarConfig(),
  required double angleDeg,
  required double cornerFrac,
  required double shadowDarkness,
  ui.Image? watermarkIcon,
  required bool applyWatermark,
}) {
  final double radius = rect.shortestSide * cornerFrac;
  final RRect rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

  canvas.save();
  if (angleDeg.abs() > 0.01) {
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.rotate(angleDeg * (math.pi / 180.0));
    canvas.translate(-rect.center.dx, -rect.center.dy);
  }

  // Layered realistic soft shadows (ambient + contact drop shadow).
  final double s = rect.shortestSide;
  canvas.drawRRect(
    rrect.shift(Offset(s * 0.025, s * 0.065)),
    Paint()
      ..color = Color.fromRGBO(0, 0, 0, shadowDarkness * 0.65)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.065),
  );
  canvas.drawRRect(
    rrect.shift(Offset(s * 0.008, s * 0.022)),
    Paint()
      ..color = Color.fromRGBO(0, 0, 0, shadowDarkness * 0.45)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.018),
  );

  // Clipped card content.
  canvas.save();
  canvas.clipRRect(rrect);
  canvas.translate(rect.left, rect.top);
  canvas.scale(
    rect.width / scene.pixelSize.width,
    rect.height / scene.pixelSize.height,
  );
  paintRenderScene(
    canvas,
    scene,
    photoImage: photoImage,
    photoImages: photoImages,
  );
  if (customPhotoBoxes.isNotEmpty) {
    paintCustomPhotoBoxes(
      canvas,
      Size(scene.pixelSize.width.toDouble(), scene.pixelSize.height.toDouble()),
      customPhotoBoxes,
      photoImages,
      photoTransforms,
    );
  }
  if (customTextBoxes.isNotEmpty) {
    paintCustomTextBoxes(
      canvas,
      Size(scene.pixelSize.width.toDouble(), scene.pixelSize.height.toDouble()),
      customTextBoxes,
    );
  }
  if (orderLinkBar.isNotEmpty) {
    paintOrderLinksBar(
      canvas,
      Size(scene.pixelSize.width.toDouble(), scene.pixelSize.height.toDouble()),
      orderLinkBar,
      palette: linkPalette,
    );
  }
  if (applyWatermark) {
    paintExportWatermark(
      canvas,
      Rect.fromLTWH(
        scene.trimRect.x,
        scene.trimRect.y,
        scene.trimRect.width,
        scene.trimRect.height,
      ),
    );
  }
  canvas.restore();

  // Crisp subtle paper rim highlight.
  canvas.drawRRect(
    rrect,
    Paint()
      ..color = const Color(0x28FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.004).clamp(0.8, 2.5),
  );

  canvas.restore();
}

void _paintProceduralBackdrop(
  Canvas canvas,
  Size size,
  MockupBackdrop backdrop,
) {
  final Rect full = Offset.zero & size;
  switch (backdrop) {
    case MockupBackdrop.studioPaper:
      canvas.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            full.topLeft,
            full.bottomRight,
            const <Color>[Color(0xFFF1F3F6), Color(0xFFDDE1E8)],
          ),
      );
      final Paint grain = Paint()..color = const Color(0x0B0F172A);
      final math.Random rng = math.Random(42);
      final int dots = ((size.width * size.height) / 1400).clamp(180, 1200).round();
      for (int i = 0; i < dots; i++) {
        canvas.drawCircle(
          Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
          1.1,
          grain,
        );
      }

    case MockupBackdrop.darkSlateWood:
      canvas.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.radial(
            Alignment(0.0, -0.25).withinRect(full),
            size.longestSide * 0.85,
            const <Color>[Color(0xFF282C34), Color(0xFF0B0D12)],
          ),
      );
      final Paint plankLine = Paint()
        ..color = const Color(0x44000000)
        ..strokeWidth = math.max(1.2, size.height * 0.0022);
      final Paint grainLine = Paint()
        ..color = const Color(0x0CFFFFFF)
        ..strokeWidth = 1.0;
      const int planks = 10;
      final double plankH = size.height / planks;
      for (int i = 0; i < planks; i++) {
        final double y = i * plankH;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), plankLine);
        canvas.drawLine(
          Offset(0, y + plankH * 0.35),
          Offset(size.width, y + plankH * 0.35),
          grainLine,
        );
        canvas.drawLine(
          Offset(0, y + plankH * 0.72),
          Offset(size.width, y + plankH * 0.72),
          grainLine,
        );
      }

    case MockupBackdrop.warmMarble:
      canvas.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            full.topLeft,
            full.bottomRight,
            const <Color>[Color(0xFFF8F4EC), Color(0xFFE7DFD3)],
          ),
      );
      final Paint vein = Paint()
        ..color = const Color(0x1C8B7D6B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, size.width * 0.0022);
      final Path p1 = Path()
        ..moveTo(0, size.height * 0.22)
        ..quadraticBezierTo(
          size.width * 0.35,
          size.height * 0.42,
          size.width,
          size.height * 0.18,
        );
      final Path p2 = Path()
        ..moveTo(0, size.height * 0.78)
        ..quadraticBezierTo(
          size.width * 0.55,
          size.height * 0.62,
          size.width,
          size.height * 0.88,
        );
      canvas.drawPath(p1, vein);
      canvas.drawPath(p2, vein);

    case MockupBackdrop.indigoVelvet:
      canvas.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.radial(
            Alignment(-0.2, -0.3).withinRect(full),
            size.longestSide * 0.9,
            const <Color>[
              Color(0xFF2563EB),
              Color(0xFF1E3A8A),
              Color(0xFF0F172A),
            ],
            const <double>[0.0, 0.52, 1.0],
          ),
      );
  }
}

/// Live preview widget painted directly inside the Export sheet.
class MockupPreviewPainter extends CustomPainter {
  const MockupPreviewPainter({
    required this.frontScene,
    required this.backScene,
    required this.layout,
    required this.backdrop,
    this.linkPalette,
    this.customPhotoBoxes = const <CustomPhotoBox>[],
    this.customTextBoxes = const <CustomTextBox>[],
    this.photoTransforms = const <String, PhotoTransform>{},
    this.orderLinkBar = const OrderLinkBarConfig(),
    this.photoImage,
    this.photoImages = const <String, ui.Image>{},
    this.watermarkIcon,
    this.applyWatermark = false,
  });

  final RenderScene frontScene;
  final RenderScene backScene;
  final MockupLayout layout;
  final MockupBackdrop backdrop;
  final ColorPalette? linkPalette;
  final List<CustomPhotoBox> customPhotoBoxes;
  final List<CustomTextBox> customTextBoxes;
  final Map<String, PhotoTransform> photoTransforms;
  final OrderLinkBarConfig orderLinkBar;
  final ui.Image? photoImage;
  final Map<String, ui.Image> photoImages;
  final ui.Image? watermarkIcon;
  final bool applyWatermark;

  @override
  void paint(Canvas canvas, Size size) {
    paintMockupCanvas(
      canvas: canvas,
      size: size,
      frontScene: frontScene,
      backScene: backScene,
      layout: layout,
      backdrop: backdrop,
      linkPalette: linkPalette,
      customPhotoBoxes: customPhotoBoxes,
      customTextBoxes: customTextBoxes,
      photoTransforms: photoTransforms,
      orderLinkBar: orderLinkBar,
      photoImage: photoImage,
      photoImages: photoImages,
      watermarkIcon: watermarkIcon,
      applyWatermark: applyWatermark,
    );
  }

  @override
  bool shouldRepaint(covariant MockupPreviewPainter oldDelegate) {
    return oldDelegate.layout != layout ||
        oldDelegate.backdrop != backdrop ||
        oldDelegate.customPhotoBoxes != customPhotoBoxes ||
        oldDelegate.customTextBoxes != customTextBoxes ||
        oldDelegate.photoTransforms != photoTransforms ||
        oldDelegate.orderLinkBar != orderLinkBar ||
        oldDelegate.frontScene != frontScene ||
        oldDelegate.backScene != backScene ||
        oldDelegate.photoImage != photoImage ||
        oldDelegate.photoImages != photoImages ||
        oldDelegate.watermarkIcon != watermarkIcon ||
        oldDelegate.applyWatermark != applyWatermark;
  }
}
