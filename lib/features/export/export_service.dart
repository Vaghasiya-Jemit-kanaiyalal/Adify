import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../core/security/order_link_validator.dart';
import '../gallery/scene_canvas.dart';
import 'export_storage.dart';
import 'mockup_renderer.dart';

enum ExportFormat { png, pdf }

class ExportResult {
  const ExportResult({
    required this.filePath,
    required this.fileName,
    required this.mimeType,
    required this.pixelWidth,
    required this.pixelHeight,
    required this.byteLength,
    this.memoryBytes,
  });

  final String filePath;
  final String fileName;
  final String mimeType;
  final int pixelWidth;
  final int pixelHeight;
  final int byteLength;
  final Uint8List? memoryBytes;
}

/// Renders the exact pure-Dart `RenderScene` at 300 DPI into PNG or
/// raster-in-PDF (preserves Hindi/Gujarati HarfBuzz shaping), OR renders a
/// full-quality studio flat-lay mockup PNG, saving strictly via scoped temp
/// storage (`S-17`).
class ExportService {
  const ExportService();

  static const String exportsSubdir = 'exports';

  /// Renders PNG bytes at [dpi] and immediately disposes native GPU/CPU bitmaps.
  Future<(Uint8List, PixelSize)> renderPngBytes({
    required TemplateSchema schema,
    required TemplateBindings bindings,
    ColorPalette? paletteOverride,
    ShapeKind? photoShapeOverride,
    double? photoBorderWidthOverride,
    List<OrderLink> orderLinks = const <OrderLink>[],
    ui.Image? photoImage,
    int dpi = 300,
    bool applyWatermark = false,
  }) async {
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

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    paintRenderScene(
      canvas,
      scene,
      photoImage: photoImage,
      applyWatermark: applyWatermark,
    );
    if (orderLinks.isNotEmpty) {
      paintOrderLinksBar(
        canvas,
        Size(scene.pixelSize.width.toDouble(), scene.pixelSize.height.toDouble()),
        orderLinks,
      );
    }

    final ui.Picture picture = recorder.endRecording();
    ui.Image? rendered;
    try {
      rendered = await picture.toImage(
        scene.pixelSize.width,
        scene.pixelSize.height,
      );
      final ByteData? data = await rendered.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null) {
        throw StateError('PNG encoding failed');
      }
      return (data.buffer.asUint8List(), scene.pixelSize);
    } finally {
      rendered?.dispose();
      picture.dispose();
    }
  }

  /// Renders a high-resolution flat-lay mockup PNG (`1920x1440` or `1600x1600`)
  /// with realistic drop shadows & procedural studio backdrop.
  Future<(Uint8List, PixelSize)> renderMockupPngBytes({
    required TemplateSchema schema,
    required TemplateBindings bindings,
    required MockupLayout layout,
    required MockupBackdrop backdrop,
    ColorPalette? paletteOverride,
    ShapeKind? photoShapeOverride,
    double? photoBorderWidthOverride,
    ui.Image? photoImage,
    bool applyWatermark = false,
  }) async {
    final PixelSize outSize = layout == MockupLayout.singleHero
        ? const PixelSize(width: 1600, height: 1600)
        : const PixelSize(width: 1920, height: 1440);

    final RenderScene backScene = SceneBuilder.build(
      schema: schema,
      bindings: bindings,
      measurer: const FlutterTextMeasurer(),
      paletteOverride: paletteOverride,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      emitImagePlaceholders: true,
      dpi: 240,
    );
    final RenderScene frontScene = buildCompanionFrontScene(
      schema: schema,
      bindings: bindings,
      paletteOverride: paletteOverride,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      dpi: 240,
    );

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    paintMockupCanvas(
      canvas: canvas,
      size: Size(outSize.width.toDouble(), outSize.height.toDouble()),
      frontScene: frontScene,
      backScene: backScene,
      layout: layout,
      backdrop: backdrop,
      photoImage: photoImage,
      applyWatermark: applyWatermark,
    );

    final ui.Picture picture = recorder.endRecording();
    ui.Image? rendered;
    try {
      rendered = await picture.toImage(outSize.width, outSize.height);
      final ByteData? data = await rendered.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null) {
        throw StateError('Mockup PNG encoding failed');
      }
      return (data.buffer.asUint8List(), outSize);
    } finally {
      rendered?.dispose();
      picture.dispose();
    }
  }

  /// Wraps a rendered high-res PNG inside a print-sized PDF (preserves Indic shaping)
  /// and overlays real clickable PDF link annotations for any validated [orderLinks].
  Future<Uint8List> wrapPngInPdf({
    required Uint8List pngBytes,
    required CanvasSize canvasSize,
    List<OrderLink> orderLinks = const <OrderLink>[],
  }) async {
    final pw.Document doc = pw.Document(title: 'PosterMint Print Export');
    final PdfPageFormat pageFormat;
    if (canvasSize.unit == CanvasUnit.mm) {
      pageFormat = PdfPageFormat(
        (canvasSize.w + (canvasSize.bleed * 2)) * PdfPageFormat.mm,
        (canvasSize.h + (canvasSize.bleed * 2)) * PdfPageFormat.mm,
      );
    } else {
      pageFormat = PdfPageFormat(
        canvasSize.w + (canvasSize.bleed * 2),
        canvasSize.h + (canvasSize.bleed * 2),
      );
    }
    final List<OrderLink> safeLinks = orderLinks
        .where(
          (OrderLink link) =>
              OrderLinkValidator.validate(link.type, link.url) is ValidOrderLink,
        )
        .toList(growable: false);
    final pw.MemoryImage img = pw.MemoryImage(pngBytes);
    final double barH = pageFormat.height * kOrderLinkBarHeightFrac;
    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Stack(
          children: <pw.Widget>[
            pw.Positioned.fill(child: pw.Image(img, fit: pw.BoxFit.fill)),
            if (safeLinks.isNotEmpty)
              pw.Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: pw.SizedBox(
                  height: barH,
                  child: pw.Row(
                    children: safeLinks
                        .map(
                          (OrderLink link) => pw.Expanded(
                            child: pw.UrlLink(
                              destination: link.url,
                              child: pw.SizedBox(height: barH),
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
    return doc.save();
  }

  /// Saves sanitized print export strictly inside app-private `cache/exports/` directory.
  Future<ExportResult> exportToTempFile({
    required String designTitle,
    required ExportFormat format,
    required TemplateSchema schema,
    required TemplateBindings bindings,
    ColorPalette? paletteOverride,
    ShapeKind? photoShapeOverride,
    double? photoBorderWidthOverride,
    List<OrderLink> orderLinks = const <OrderLink>[],
    ui.Image? photoImage,
    bool applyWatermark = false,
  }) async {
    final (Uint8List pngBytes, PixelSize px) = await renderPngBytes(
      schema: schema,
      bindings: bindings,
      paletteOverride: paletteOverride,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      orderLinks: orderLinks,
      photoImage: photoImage,
      dpi: 300,
      applyWatermark: applyWatermark,
    );

    final String ext = format == ExportFormat.pdf ? 'pdf' : 'png';
    final String mimeType =
        format == ExportFormat.pdf ? 'application/pdf' : 'image/png';
    final Uint8List outBytes = format == ExportFormat.pdf
        ? await wrapPngInPdf(
            pngBytes: pngBytes,
            canvasSize: schema.size,
            orderLinks: orderLinks,
          )
        : pngBytes;

    final String fileName = FilenameSanitizer.buildExportFilename(
      rawName: designTitle,
      extension: ext,
      timestampUtc: DateTime.now().toUtc(),
    );

    final StoredExport stored = await saveExportPayload(
      bytes: outBytes,
      fileName: fileName,
      mimeType: mimeType,
    );

    return ExportResult(
      filePath: stored.filePath,
      fileName: stored.fileName,
      mimeType: stored.mimeType,
      pixelWidth: px.width,
      pixelHeight: px.height,
      byteLength: outBytes.length,
      memoryBytes: stored.memoryBytes,
    );
  }

  /// Saves sanitized studio mockup PNG export strictly inside scoped temp storage.
  Future<ExportResult> exportMockupToTempFile({
    required String designTitle,
    required MockupLayout layout,
    required MockupBackdrop backdrop,
    required TemplateSchema schema,
    required TemplateBindings bindings,
    ColorPalette? paletteOverride,
    ShapeKind? photoShapeOverride,
    double? photoBorderWidthOverride,
    ui.Image? photoImage,
    bool applyWatermark = false,
  }) async {
    final (Uint8List pngBytes, PixelSize px) = await renderMockupPngBytes(
      schema: schema,
      bindings: bindings,
      layout: layout,
      backdrop: backdrop,
      paletteOverride: paletteOverride,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      photoImage: photoImage,
      applyWatermark: applyWatermark,
    );

    final String fileName = FilenameSanitizer.buildExportFilename(
      rawName: '${designTitle}_mockup',
      extension: 'png',
      timestampUtc: DateTime.now().toUtc(),
    );

    final StoredExport stored = await saveExportPayload(
      bytes: pngBytes,
      fileName: fileName,
      mimeType: 'image/png',
    );

    return ExportResult(
      filePath: stored.filePath,
      fileName: stored.fileName,
      mimeType: stored.mimeType,
      pixelWidth: px.width,
      pixelHeight: px.height,
      byteLength: pngBytes.length,
      memoryBytes: stored.memoryBytes,
    );
  }

  /// Shares an exported file via scoped Android `FileProvider` (or browser download on web).
  Future<void> shareExport(ExportResult result, {String? subject}) async {
    await shareStoredExport(
      StoredExport(
        filePath: result.filePath,
        fileName: result.fileName,
        mimeType: result.mimeType,
        memoryBytes: result.memoryBytes,
      ),
      subject: subject ?? 'PosterMint Design',
    );
  }

  /// Deletes all temporary export files on startup or logout (`S-11`, `S-17`).
  Future<void> cleanupTempExports() => cleanupStoredExports();
}
