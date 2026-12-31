import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:postermint_renderer/postermint_renderer.dart';

import '../gallery/scene_canvas.dart';
import 'export_storage.dart';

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
/// raster-in-PDF (preserves Hindi/Gujarati HarfBuzz shaping) and writes only
/// into the scoped `cache/exports/` directory (`S-17`).
class ExportService {
  const ExportService();

  static const String exportsSubdir = 'exports';

  /// Renders PNG bytes at [dpi] and immediately disposes native GPU/CPU bitmaps.
  Future<(Uint8List, PixelSize)> renderPngBytes({
    required TemplateSchema schema,
    required TemplateBindings bindings,
    ColorPalette? paletteOverride,
    ui.Image? photoImage,
    int dpi = 300,
    bool applyWatermark = false,
  }) async {
    final RenderScene scene = SceneBuilder.build(
      schema: schema,
      bindings: bindings,
      measurer: const FlutterTextMeasurer(),
      paletteOverride: paletteOverride,
      dpi: dpi,
    );

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    final double w = scene.pixelSize.width.toDouble();
    final double h = scene.pixelSize.height.toDouble();

    // Background fill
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
          if (photoImage != null) {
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
            canvas.save();
            canvas.clipRect(rect);
            canvas.drawImageRect(photoImage, src, dst, Paint());
            canvas.restore();
          } else {
            canvas.drawRect(rect, Paint()..color = const Color(0xFF374151));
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
            textAlign: switch (cmd.align) {
              TextAlignMode.left => TextAlign.left,
              TextAlignMode.center => TextAlign.center,
              TextAlignMode.right => TextAlign.right,
            },
            textDirection: TextDirection.ltr,
            maxLines: cmd.maxLines,
            ellipsis: '…',
          )..layout(minWidth: rect.width, maxWidth: rect.width);

          final double dy = rect.top + ((rect.height - painter.height) / 2);
          painter.paint(canvas, Offset(rect.left, dy < rect.top ? rect.top : dy));
          painter.dispose();
      }
    }

    if (applyWatermark) {
      final double wmSize = (h * 0.04).clamp(16.0, 48.0);
      final TextPainter wm = TextPainter(
        text: TextSpan(
          text: 'Made with PosterMint',
          style: TextStyle(
            color: const Color(0x88FFFFFF),
            fontSize: wmSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      wm.paint(canvas, Offset(w - wm.width - 16, h - wm.height - 12));
      wm.dispose();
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

  /// Wraps a rendered high-res PNG inside a print-sized PDF (preserves Indic shaping).
  Future<Uint8List> wrapPngInPdf({
    required Uint8List pngBytes,
    required CanvasSize canvasSize,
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
    final pw.MemoryImage img = pw.MemoryImage(pngBytes);
    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(img, fit: pw.BoxFit.fill),
      ),
    );
    return doc.save();
  }

  /// Saves sanitized export strictly inside app-private `cache/exports/` directory.
  Future<ExportResult> exportToTempFile({
    required String designTitle,
    required ExportFormat format,
    required TemplateSchema schema,
    required TemplateBindings bindings,
    ColorPalette? paletteOverride,
    ui.Image? photoImage,
    bool applyWatermark = false,
  }) async {
    final (Uint8List pngBytes, PixelSize px) = await renderPngBytes(
      schema: schema,
      bindings: bindings,
      paletteOverride: paletteOverride,
      photoImage: photoImage,
      dpi: 300,
      applyWatermark: applyWatermark,
    );

    final String ext = format == ExportFormat.pdf ? 'pdf' : 'png';
    final String mimeType =
        format == ExportFormat.pdf ? 'application/pdf' : 'image/png';
    final Uint8List outBytes = format == ExportFormat.pdf
        ? await wrapPngInPdf(pngBytes: pngBytes, canvasSize: schema.size)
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

  Color _parseColor(String hex) {
    final int rgb = ContrastResolver.parseHexColor(hex);
    return Color(0xFF000000 | rgb);
  }
}
