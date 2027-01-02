import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../core/security/order_link_validator.dart';
import '../editor/custom_photo_box.dart';
import '../editor/custom_textbox.dart';
import '../gallery/scene_canvas.dart';
import 'export_storage.dart';
import 'mockup_renderer.dart';

enum ExportFormat { png, pdf, fullScreen }

class ExportResult {
  const ExportResult({
    required this.filePath,
    required this.fileName,
    required this.mimeType,
    required this.pixelWidth,
    required this.pixelHeight,
    required this.byteLength,
    this.memoryBytes,
    this.savedToDownloads = false,
    this.downloadLocation,
  });

  final String filePath;
  final String fileName;
  final String mimeType;
  final int pixelWidth;
  final int pixelHeight;
  final int byteLength;
  final Uint8List? memoryBytes;
  final bool savedToDownloads;
  final String? downloadLocation;
}

/// Builds `<user title> GO Poster.<ext>` safely (strips slashes, `..`,
/// illegal filename characters, and control chars; allows only `png`/`pdf`).
String buildBrandedDownloadFilename({
  required String rawTitle,
  required String extension,
}) {
  final String ext = extension.toLowerCase().trim();
  if (ext != 'png' && ext != 'pdf') {
    throw ArgumentError.value(
      extension,
      'extension',
      'Only png and pdf exports are allowed',
    );
  }
  String cleaned = rawTitle
      .replaceAll(RegExp(r'\.\.+'), '')
      .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F\x7F]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  // Trim leading/trailing dots & spaces so Windows/Android never misparse extension.
  cleaned = cleaned.replaceAll(RegExp(r'^[.\s]+|[.\s]+$'), '');
  if (cleaned.isEmpty) {
    cleaned = 'Design';
  }
  if (cleaned.length > 60) {
    cleaned = cleaned.substring(0, 60).trim();
  }
  final String lower = cleaned.toLowerCase();
  if (lower.endsWith('go poster')) {
    return '$cleaned.$ext';
  }
  return '$cleaned GO Poster.$ext';
}

/// Renders the exact pure-Dart `RenderScene` at 300 DPI into PNG or
/// raster-in-PDF (preserves Hindi/Gujarati HarfBuzz shaping), OR renders a
/// full-quality studio flat-lay mockup PNG, saving strictly via scoped temp
/// storage (`S-17`).
class ExportService {
  const ExportService();

  static const String exportsSubdir = 'exports';
  static const String watermarkAssetPath = 'assets/images/watermark_icon.png';

  Future<ui.Image?> _loadWatermarkIcon() async {
    try {
      final ByteData raw = await rootBundle.load(watermarkAssetPath);
      final ui.Codec codec = await ui.instantiateImageCodec(
        raw.buffer.asUint8List(),
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  /// Renders PNG bytes at [dpi] and immediately disposes native GPU/CPU bitmaps.
  Future<(Uint8List, PixelSize)> renderPngBytes({
    required TemplateSchema schema,
    required TemplateBindings bindings,
    ColorPalette? paletteOverride,
    String? textColorOverride,
    Map<int, String> layerTextColors = const <int, String>{},
    ShapeKind? photoShapeOverride,
    double? photoBorderWidthOverride,
    Map<String, PhotoTransform> photoTransforms = const <String, PhotoTransform>{},
    Map<int, LayerOffset> layerOffsets = const <int, LayerOffset>{},
    List<CustomPhotoBox> customPhotoBoxes = const <CustomPhotoBox>[],
    List<CustomTextBox> customTextBoxes = const <CustomTextBox>[],
    OrderLinkBarConfig orderLinkBar = const OrderLinkBarConfig(),
    ui.Image? photoImage,
    Map<String, ui.Image> photoImages = const <String, ui.Image>{},
    int dpi = 300,
    bool applyWatermark = false,
    bool trimOnly = false,
  }) async {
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

    final ui.Image? watermarkIcon =
        applyWatermark ? await _loadWatermarkIcon() : null;
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    final Size fullSize = Size(
      scene.pixelSize.width.toDouble(),
      scene.pixelSize.height.toDouble(),
    );
    final Rect trimRect = Rect.fromLTWH(
      scene.trimRect.x,
      scene.trimRect.y,
      scene.trimRect.width,
      scene.trimRect.height,
    );
    final int outW = trimOnly
        ? scene.trimRect.width.round().clamp(16, 8192)
        : scene.pixelSize.width;
    final int outH = trimOnly
        ? scene.trimRect.height.round().clamp(16, 8192)
        : scene.pixelSize.height;

    if (trimOnly) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()));
      canvas.translate(-trimRect.left, -trimRect.top);
    }
    paintRenderScene(
      canvas,
      scene,
      photoImage: photoImage,
      photoImages: photoImages,
    );
    if (customPhotoBoxes.isNotEmpty) {
      paintCustomPhotoBoxes(
        canvas,
        fullSize,
        customPhotoBoxes,
        photoImages,
        photoTransforms,
      );
    }
    if (customTextBoxes.isNotEmpty) {
      paintCustomTextBoxes(canvas, fullSize, customTextBoxes);
    }
    if (orderLinkBar.isNotEmpty) {
      paintOrderLinksBar(
        canvas,
        fullSize,
        orderLinkBar,
        palette: paletteOverride ?? schema.colors,
      );
    }
    if (trimOnly) {
      canvas.restore();
    }
    if (applyWatermark) {
      paintExportWatermark(
        canvas,
        trimOnly
            ? Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble())
            : trimRect,
      );
    }

    final ui.Picture picture = recorder.endRecording();
    ui.Image? rendered;
    try {
      rendered = await picture.toImage(outW, outH);
      final ByteData? data = await rendered.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (data == null) {
        throw StateError('PNG encoding failed');
      }
      return (data.buffer.asUint8List(), PixelSize(width: outW, height: outH));
    } finally {
      rendered?.dispose();
      picture.dispose();
      watermarkIcon?.dispose();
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
    String? textColorOverride,
    Map<int, String> layerTextColors = const <int, String>{},
    ShapeKind? photoShapeOverride,
    double? photoBorderWidthOverride,
    Map<String, PhotoTransform> photoTransforms = const <String, PhotoTransform>{},
    Map<int, LayerOffset> layerOffsets = const <int, LayerOffset>{},
    List<CustomPhotoBox> customPhotoBoxes = const <CustomPhotoBox>[],
    List<CustomTextBox> customTextBoxes = const <CustomTextBox>[],
    OrderLinkBarConfig orderLinkBar = const OrderLinkBarConfig(),
    ui.Image? photoImage,
    Map<String, ui.Image> photoImages = const <String, ui.Image>{},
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
      textColorOverride: textColorOverride,
      layerTextColors: layerTextColors,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      photoTransforms: photoTransforms,
      layerOffsets: layerOffsets,
      emitImagePlaceholders: true,
      dpi: 240,
    );
    final RenderScene frontScene = buildCompanionFrontScene(
      schema: schema,
      bindings: bindings,
      paletteOverride: paletteOverride,
      textColorOverride: textColorOverride,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      dpi: 240,
    );

    final ui.Image? watermarkIcon =
        applyWatermark ? await _loadWatermarkIcon() : null;
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    paintMockupCanvas(
      canvas: canvas,
      size: Size(outSize.width.toDouble(), outSize.height.toDouble()),
      frontScene: frontScene,
      backScene: backScene,
      layout: layout,
      backdrop: backdrop,
      linkPalette: paletteOverride ?? schema.colors,
      customPhotoBoxes: customPhotoBoxes,
      customTextBoxes: customTextBoxes,
      photoTransforms: photoTransforms,
      orderLinkBar: orderLinkBar,
      photoImage: photoImage,
      photoImages: photoImages,
      watermarkIcon: watermarkIcon,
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
      watermarkIcon?.dispose();
    }
  }

  /// Wraps a rendered high-res PNG inside a print-sized PDF (preserves Indic shaping)
  /// and overlays real clickable PDF link annotations for any validated [orderLinkBar].
  Future<Uint8List> wrapPngInPdf({
    required Uint8List pngBytes,
    required CanvasSize canvasSize,
    OrderLinkBarConfig orderLinkBar = const OrderLinkBarConfig(),
  }) async {
    final pw.Document doc = pw.Document(title: 'GO Poster Print Export');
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
    final List<OrderLink> safeLinks = orderLinkBar.links
        .where(
          (OrderLink link) =>
              OrderLinkValidator.validate(link.type, link.url) is ValidOrderLink,
        )
        .toList(growable: false);
    final pw.MemoryImage img = pw.MemoryImage(pngBytes);
    final Size pageSize = Size(pageFormat.width, pageFormat.height);
    final OrderLinkBarConfig safeConfig = OrderLinkBarConfig(
      links: safeLinks,
      style: orderLinkBar.style,
      shape: orderLinkBar.shape,
      size: orderLinkBar.size,
      colorMode: orderLinkBar.colorMode,
      customColorHex: orderLinkBar.customColorHex,
    );
    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Stack(
          children: <pw.Widget>[
            pw.Positioned.fill(child: pw.Image(img, fit: pw.BoxFit.fill)),
            for (int i = 0; i < safeConfig.links.length; i++)
              () {
                final Rect btnRect = computeOrderLinkRect(
                  pageSize,
                  safeConfig,
                  i,
                );
                return pw.Positioned(
                  left: btnRect.left,
                  top: btnRect.top,
                  child: pw.SizedBox(
                    width: btnRect.width,
                    height: btnRect.height,
                    child: pw.UrlLink(
                      destination: safeConfig.links[i].url,
                      child: pw.SizedBox(
                        width: btnRect.width,
                        height: btnRect.height,
                      ),
                    ),
                  ),
                );
              }(),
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
    String? textColorOverride,
    Map<int, String> layerTextColors = const <int, String>{},
    ShapeKind? photoShapeOverride,
    double? photoBorderWidthOverride,
    Map<String, PhotoTransform> photoTransforms = const <String, PhotoTransform>{},
    Map<int, LayerOffset> layerOffsets = const <int, LayerOffset>{},
    List<CustomPhotoBox> customPhotoBoxes = const <CustomPhotoBox>[],
    List<CustomTextBox> customTextBoxes = const <CustomTextBox>[],
    OrderLinkBarConfig orderLinkBar = const OrderLinkBarConfig(),
    ui.Image? photoImage,
    Map<String, ui.Image> photoImages = const <String, ui.Image>{},
    bool applyWatermark = false,
  }) async {
    final (Uint8List pngBytes, PixelSize px) = await renderPngBytes(
      schema: schema,
      bindings: bindings,
      paletteOverride: paletteOverride,
      textColorOverride: textColorOverride,
      layerTextColors: layerTextColors,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      photoTransforms: photoTransforms,
      layerOffsets: layerOffsets,
      customPhotoBoxes: customPhotoBoxes,
      customTextBoxes: customTextBoxes,
      orderLinkBar: orderLinkBar,
      photoImage: photoImage,
      photoImages: photoImages,
      dpi: 300,
      applyWatermark: applyWatermark,
      trimOnly: format == ExportFormat.fullScreen,
    );

    final String ext = format == ExportFormat.pdf ? 'pdf' : 'png';
    final String mimeType =
        format == ExportFormat.pdf ? 'application/pdf' : 'image/png';
    final Uint8List outBytes = format == ExportFormat.pdf
        ? await wrapPngInPdf(
            pngBytes: pngBytes,
            canvasSize: schema.size,
            orderLinkBar: orderLinkBar,
          )
        : pngBytes;

    final String fileName = buildBrandedDownloadFilename(
      rawTitle: designTitle,
      extension: ext,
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
      savedToDownloads: stored.savedToDownloads,
      downloadLocation: stored.downloadLocation,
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
    String? textColorOverride,
    Map<int, String> layerTextColors = const <int, String>{},
    ShapeKind? photoShapeOverride,
    double? photoBorderWidthOverride,
    Map<String, PhotoTransform> photoTransforms = const <String, PhotoTransform>{},
    Map<int, LayerOffset> layerOffsets = const <int, LayerOffset>{},
    List<CustomPhotoBox> customPhotoBoxes = const <CustomPhotoBox>[],
    List<CustomTextBox> customTextBoxes = const <CustomTextBox>[],
    OrderLinkBarConfig orderLinkBar = const OrderLinkBarConfig(),
    ui.Image? photoImage,
    Map<String, ui.Image> photoImages = const <String, ui.Image>{},
    bool applyWatermark = false,
  }) async {
    final (Uint8List pngBytes, PixelSize px) = await renderMockupPngBytes(
      schema: schema,
      bindings: bindings,
      layout: layout,
      backdrop: backdrop,
      paletteOverride: paletteOverride,
      textColorOverride: textColorOverride,
      layerTextColors: layerTextColors,
      photoShapeOverride: photoShapeOverride,
      photoBorderWidthOverride: photoBorderWidthOverride,
      photoTransforms: photoTransforms,
      layerOffsets: layerOffsets,
      customPhotoBoxes: customPhotoBoxes,
      customTextBoxes: customTextBoxes,
      orderLinkBar: orderLinkBar,
      photoImage: photoImage,
      photoImages: photoImages,
      applyWatermark: applyWatermark,
    );

    final String fileName = buildBrandedDownloadFilename(
      rawTitle: '$designTitle Mockup',
      extension: 'png',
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
      savedToDownloads: stored.savedToDownloads,
      downloadLocation: stored.downloadLocation,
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
      subject: subject ?? 'GO Poster Design',
    );
  }

  /// Deletes all temporary export files on startup or logout (`S-11`, `S-17`).
  Future<void> cleanupTempExports() => cleanupStoredExports();
}
