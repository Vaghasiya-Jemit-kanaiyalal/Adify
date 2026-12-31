import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/security/open_external_url.dart';
import '../../core/security/order_link_validator.dart';
import '../../core/theme/app_theme.dart';
import '../../data/contracts/models.dart';
import '../consent/consent_sheet.dart';
import '../export/export_service.dart';
import '../export/mockup_renderer.dart';
import '../export/photo_validator.dart';
import '../gallery/scene_canvas.dart';
import 'custom_textbox.dart';
import 'editor_history.dart';

/// Immutable snapshot tracked inside the editor's undo/redo stack.
class EditorSnapshot {
  const EditorSnapshot({
    required this.title,
    required this.texts,
    required this.paletteIndex,
    this.textColorOverride,
    this.photoShapeOverride,
    this.photoBorderWidthOverride,
  });

  final String title;
  final Map<String, String> texts;
  final int paletteIndex;
  final String? textColorOverride;
  final ShapeKind? photoShapeOverride;
  final double? photoBorderWidthOverride;

  EditorSnapshot copyWith({
    String? title,
    Map<String, String>? texts,
    int? paletteIndex,
    String? textColorOverride,
    bool clearTextColor = false,
    ShapeKind? photoShapeOverride,
    bool clearPhotoShape = false,
    double? photoBorderWidthOverride,
    bool clearPhotoBorder = false,
  }) {
    return EditorSnapshot(
      title: title ?? this.title,
      texts: texts ?? this.texts,
      paletteIndex: paletteIndex ?? this.paletteIndex,
      textColorOverride:
          clearTextColor ? null : (textColorOverride ?? this.textColorOverride),
      photoShapeOverride:
          clearPhotoShape ? null : (photoShapeOverride ?? this.photoShapeOverride),
      photoBorderWidthOverride: clearPhotoBorder
          ? null
          : (photoBorderWidthOverride ?? this.photoBorderWidthOverride),
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! EditorSnapshot) {
      return false;
    }
    if (other.title != title ||
        other.paletteIndex != paletteIndex ||
        other.textColorOverride != textColorOverride ||
        other.photoShapeOverride != photoShapeOverride ||
        other.photoBorderWidthOverride != photoBorderWidthOverride ||
        other.texts.length != texts.length) {
      return false;
    }
    for (final MapEntry<String, String> e in texts.entries) {
      if (other.texts[e.key] != e.value) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        title,
        paletteIndex,
        textColorOverride,
        photoShapeOverride,
        photoBorderWidthOverride,
        texts.length,
      );
}

/// Phase 3 full editor:
/// - Live canvas with custom photo frame shapes & vector accents
/// - Always-visible undo/redo + save + export controls
/// - Contextual bottom panel (Text, Colors, Photo + Shape picker)
/// - Dual export sheet: 300 DPI Print (PNG/PDF) OR Studio Flat-Lay Mockup PNG
class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({
    required this.templateId,
    this.existingDesignId,
    super.key,
  });

  final String templateId;
  final String? existingDesignId;

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  static const List<ColorPalette> _palettePresets = <ColorPalette>[
    ColorPalette(
      primary: '#B91C1C',
      accent: '#FACC15',
      text: '#FFFFFF',
      background: '#FFFFFF',
    ),
    ColorPalette(
      primary: '#1E1B4B',
      accent: '#F97316',
      text: '#FFFFFF',
      background: '#FFF7ED',
    ),
    ColorPalette(
      primary: '#0F766E',
      accent: '#FACC15',
      text: '#FFFFFF',
      background: '#042F2E',
    ),
    ColorPalette(
      primary: '#4338CA',
      accent: '#22C55E',
      text: '#FFFFFF',
      background: '#EEF2FF',
    ),
    ColorPalette(
      primary: '#141416',
      accent: '#F59E0B',
      text: '#FFFFFF',
      background: '#141416',
    ),
  ];

  final ExportService _exportService = const ExportService();
  final ImagePicker _picker = ImagePicker();
  final TransformationController _transformCtrl = TransformationController();

  TemplateCatalogItem? _template;
  EditorHistory<EditorSnapshot>? _history;
  ui.Image? _photoImage;
  String? _designId;
  int _revision = 0;
  int _activeTool = 0; // 0 = Text, 1 = Colors, 2 = Photo, 3 = Links
  bool _saving = false;
  bool _exporting = false;
  bool _initialized = false;
  bool _showOrderButtons = false;
  String _websiteUrl = '';
  String _swiggyUrl = '';
  String _zomatoUrl = '';

  // Interactive zoom, pan/move mode, component offsets, and extra textboxes.
  bool _moveMode = true;
  double _zoomScale = 1.0;
  Map<int, LayerOffset> _layerOffsets = <int, LayerOffset>{};
  List<CustomTextBox> _customTextBoxes = <CustomTextBox>[];
  int? _selectedLayerIndex;
  String? _selectedCustomBoxId;

  void _setZoom(double target) {
    final double clamped = target.clamp(0.6, 3.5);
    setState(() {
      _zoomScale = clamped;
      _transformCtrl.value = Matrix4.identity()
        ..scaleByDouble(clamped, clamped, 1.0, 1.0);
    });
  }

  void _onDragLayerDelta(int layerIndex, double dxFrac, double dyFrac) {
    final LayerOffset current = _layerOffsets[layerIndex] ?? LayerOffset.zero;
    final LayerOffset updated = LayerOffset(
      dx: current.dx + dxFrac,
      dy: current.dy + dyFrac,
      dw: current.dw,
      dh: current.dh,
    ).clamped();
    setState(() {
      _layerOffsets = Map<int, LayerOffset>.from(_layerOffsets)
        ..[layerIndex] = updated;
    });
  }

  void _onResizeLayerDelta(
    int layerIndex,
    double dxFrac,
    double dyFrac,
    double dwFrac,
    double dhFrac,
  ) {
    final LayerOffset current = _layerOffsets[layerIndex] ?? LayerOffset.zero;
    final LayerOffset updated = LayerOffset(
      dx: current.dx + dxFrac,
      dy: current.dy + dyFrac,
      dw: current.dw + dwFrac,
      dh: current.dh + dhFrac,
    ).clamped();
    setState(() {
      _layerOffsets = Map<int, LayerOffset>.from(_layerOffsets)
        ..[layerIndex] = updated;
    });
  }

  void _onResizeCustomBoxDelta(String boxId, double sizeDelta) {
    setState(() {
      _customTextBoxes = _customTextBoxes
          .map(
            (CustomTextBox b) => b.id == boxId
                ? b.copyWith(fontSizeFrac: b.fontSizeFrac + sizeDelta)
                : b,
          )
          .toList(growable: false);
    });
  }

  void _onDragCustomBoxDelta(String boxId, double dxFrac, double dyFrac) {
    setState(() {
      _customTextBoxes = _customTextBoxes
          .map(
            (CustomTextBox b) =>
                b.id == boxId ? b.copyWith(x: b.x + dxFrac, y: b.y + dyFrac) : b,
          )
          .toList(growable: false);
    });
  }

  void _addCustomTextBox() {
    if (_customTextBoxes.length >= CustomTextBox.maxBoxes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 12 extra textboxes per design.')),
      );
      return;
    }
    final String id = 'tb_${DateTime.now().microsecondsSinceEpoch}';
    final double staggerY = (0.28 + (_customTextBoxes.length * 0.08)).clamp(0.18, 0.82);
    final CustomTextBox box = CustomTextBox(
      id: id,
      text: 'Extra Text',
      x: 0.5,
      y: staggerY,
      fontSizeFrac: 0.06,
      colorHex: '#FACC15',
    );
    setState(() {
      _customTextBoxes = <CustomTextBox>[..._customTextBoxes, box];
      _selectedLayerIndex = null;
      _selectedCustomBoxId = id;
      _moveMode = true;
    });
  }

  void _updateCustomTextBox(CustomTextBox updated) {
    setState(() {
      _customTextBoxes = _customTextBoxes
          .map((CustomTextBox b) => b.id == updated.id ? updated : b)
          .toList(growable: false);
    });
  }

  void _deleteCustomTextBox(String boxId) {
    setState(() {
      _customTextBoxes = _customTextBoxes
          .where((CustomTextBox b) => b.id != boxId)
          .toList(growable: false);
      if (_selectedCustomBoxId == boxId) {
        _selectedCustomBoxId = null;
      }
    });
  }

  OrderLinkStyle _linkStyle = OrderLinkStyle.button;
  OrderLinkSize _linkSize = OrderLinkSize.medium;
  OrderLinkColorMode _linkColorMode = OrderLinkColorMode.matchCard;
  String? _linkCustomColorHex;
  Map<OrderLinkType, (double, double, double, double)> _linkRects =
      <OrderLinkType, (double, double, double, double)>{};
  OrderLinkType? _selectedOrderLinkType;
  String _websiteLabel = '';
  String _swiggyLabel = '';
  String _zomatoLabel = '';

  OrderLinkBarConfig get _validatedOrderLinkBar {
    if (!_showOrderButtons) {
      return const OrderLinkBarConfig();
    }
    final List<OrderLink> out = <OrderLink>[];
    void maybeAdd(OrderLinkType type, String rawUrl, String rawLabel) {
      final OrderLinkValidation res = OrderLinkValidator.validate(type, rawUrl);
      if (res is ValidOrderLink) {
        final String cleanLabel = TemplateValidator.sanitizeText(rawLabel).trim();
        final (double, double, double, double)? rect = _linkRects[type];
        out.add(
          OrderLink(
            type: type,
            url: res.normalizedUrl,
            customLabel: cleanLabel.isEmpty ? null : cleanLabel,
            xFrac: rect?.$1,
            yFrac: rect?.$2,
            wFrac: rect?.$3,
            hFrac: rect?.$4,
          ),
        );
      }
    }

    maybeAdd(OrderLinkType.swiggy, _swiggyUrl, _swiggyLabel);
    maybeAdd(OrderLinkType.zomato, _zomatoUrl, _zomatoLabel);
    maybeAdd(OrderLinkType.website, _websiteUrl, _websiteLabel);
    return OrderLinkBarConfig(
      links: List<OrderLink>.unmodifiable(out),
      style: _linkStyle,
      size: _linkSize,
      colorMode: _linkColorMode,
      customColorHex: _linkCustomColorHex,
    );
  }

  void _onUpdateOrderLinkRect(
    OrderLinkType type,
    double xFrac,
    double yFrac,
    double wFrac,
    double hFrac,
  ) {
    setState(() {
      _linkRects = Map<OrderLinkType, (double, double, double, double)>.from(
        _linkRects,
      )..[type] = (xFrac, yFrac, wFrac, hFrac);
    });
  }

  Future<void> _handleTapOrderLink(OrderLink link) async {
    final OrderLinkValidation check =
        OrderLinkValidator.validate(link.type, link.url);
    if (check is! ValidOrderLink) {
      return;
    }
    final bool opened = await openValidatedHttpsUrl(check.normalizedUrl);
    if (!opened && mounted) {
      await Clipboard.setData(ClipboardData(text: check.normalizedUrl));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Copied ${link.type.label} link (clickable directly inside exported PDF).',
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _transformCtrl.dispose();
    _photoImage?.dispose();
    super.dispose();
  }

  Future<void> _hydrate() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    final TemplateCatalogItem? tpl =
        await ref.read(templateRepositoryProvider).getById(widget.templateId);
    final String userId = ref.read(activeUserIdProvider);
    final BusinessProfile? business =
        await ref.read(profileRepositoryProvider).getBusiness(userId);
    SavedDesign? existing;
    if (widget.existingDesignId != null) {
      final List<SavedDesign> list =
          await ref.read(designRepositoryProvider).listByUser(userId);
      for (final SavedDesign item in list) {
        if (item.id == widget.existingDesignId) {
          existing = item;
          break;
        }
      }
    }

    if (!mounted) {
      return;
    }
    final Map<String, String> initialTexts = <String, String>{};
    void putIfPresent(String key, String? value) {
      if (value != null && value.trim().isNotEmpty) {
        initialTexts[key] = value;
      }
    }

    if (existing != null) {
      initialTexts.addAll(existing.bindings);
    } else if (business != null) {
      putIfPresent('business.name', business.name);
      putIfPresent('business.tagline', business.tagline);
      putIfPresent('business.phone', business.phone);
      putIfPresent('business.address', business.address);
    }

    setState(() {
      _template = tpl;
      _designId = existing?.id;
      _revision = existing?.revision ?? 0;
      _history = EditorHistory<EditorSnapshot>(
        EditorSnapshot(
          title: existing?.title ?? (tpl?.title ?? 'My Design'),
          texts: Map<String, String>.unmodifiable(initialTexts),
          paletteIndex: 0,
        ),
      );
    });
  }

  int _textResetTick = 0;

  void _updateText(String key, String value) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    final Map<String, String> next = Map<String, String>.from(h.current.texts);
    final String clean = TemplateValidator.sanitizeText(value);
    if (clean.trim().isEmpty) {
      next.remove(key);
    } else {
      next[key] = clean;
    }
    setState(() {
      h.push(h.current.copyWith(texts: Map<String, String>.unmodifiable(next)));
    });
  }

  void _selectPalette(int index) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      h.push(h.current.copyWith(paletteIndex: index));
    });
  }

  void _selectTextColor(String? hex) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      h.push(
        hex == null
            ? h.current.copyWith(clearTextColor: true)
            : h.current.copyWith(textColorOverride: hex),
      );
    });
  }

  void _selectPhotoShape(ShapeKind? shape) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      h.push(
        shape == null
            ? h.current.copyWith(clearPhotoShape: true)
            : h.current.copyWith(photoShapeOverride: shape),
      );
    });
  }

  void _selectPhotoBorder(double? widthFrac) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      h.push(
        widthFrac == null
            ? h.current.copyWith(clearPhotoBorder: true)
            : h.current.copyWith(photoBorderWidthOverride: widthFrac),
      );
    });
  }

  Future<void> _pickPhoto() async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
    );
    if (file == null) {
      return;
    }
    final Uint8List bytes = await file.readAsBytes();
    final PhotoValidationResult check =
        PhotoValidator.validateBytes(bytes, fileName: file.name);
    if (check is InvalidPhoto) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(check.reason)),
        );
      }
      return;
    }

    final ui.Codec codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 1600,
    );
    final ui.FrameInfo frame = await codec.getNextFrame();
    codec.dispose();

    if (!mounted) {
      frame.image.dispose();
      return;
    }
    setState(() {
      _photoImage?.dispose();
      _photoImage = frame.image;
    });
  }

  Future<void> _save() async {
    final TemplateCatalogItem? tpl = _template;
    final EditorHistory<EditorSnapshot>? h = _history;
    if (tpl == null || h == null || _saving) {
      return;
    }
    final AppStrings strings = ref.read(appStringsProvider);
    final String userId = ref.read(activeUserIdProvider);

    final ConsentRecord? consent =
        await ref.read(consentRepositoryProvider).getLatest(userId);
    if (consent == null || !consent.isActive) {
      if (!mounted) {
        return;
      }
      final bool accepted = await showDpdpConsentSheet(context);
      if (!accepted) {
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final String id =
          _designId ?? 'd_${DateTime.now().toUtc().microsecondsSinceEpoch}';
      final SavedDesign saved =
          await ref.read(designRepositoryProvider).saveDesign(
                SavedDesign(
                  id: id,
                  userId: userId,
                  title: h.current.title,
                  templateId: tpl.id,
                  templateVersion: tpl.version,
                  revision: _revision,
                  bindings: h.current.texts,
                  updatedAt: DateTime.now().toUtc(),
                ),
              );
      _designId = saved.id;
      _revision = saved.revision;
      ref.invalidate(myDesignsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.savedMessage)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  TemplateBindings _currentBindings(EditorSnapshot snap) {
    return TemplateBindings(
      texts: snap.texts,
      imageAssetIds: _photoImage != null
          ? const <String, String>{'photo': 'local_picked_photo'}
          : const <String, String>{},
    );
  }

  Future<void> _exportPrint(ExportFormat format) async {
    final TemplateCatalogItem? tpl = _template;
    final EditorHistory<EditorSnapshot>? h = _history;
    if (tpl == null || h == null || _exporting) {
      return;
    }
    final bool isPro = ref.read(entitlementProvider).valueOrNull?.isPro ?? false;
    setState(() => _exporting = true);
    try {
      final ExportResult result = await _exportService.exportToTempFile(
        designTitle: h.current.title,
        format: format,
        schema: tpl.schema,
        bindings: _currentBindings(h.current),
        paletteOverride: h.current.paletteIndex == 0
            ? null
            : _palettePresets[h.current.paletteIndex],
        textColorOverride: h.current.textColorOverride,
        photoShapeOverride: h.current.photoShapeOverride,
        photoBorderWidthOverride: h.current.photoBorderWidthOverride,
        layerOffsets: _layerOffsets,
        customTextBoxes: _customTextBoxes,
        orderLinkBar: _validatedOrderLinkBar,
        photoImage: _photoImage,
        applyWatermark: !isPro,
      );
      _showExportSuccess(result);
    } catch (_) {
      _showExportError();
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  Future<void> _exportMockup(
    MockupLayout layout,
    MockupBackdrop backdrop,
  ) async {
    final TemplateCatalogItem? tpl = _template;
    final EditorHistory<EditorSnapshot>? h = _history;
    if (tpl == null || h == null || _exporting) {
      return;
    }
    final bool isPro = ref.read(entitlementProvider).valueOrNull?.isPro ?? false;
    setState(() => _exporting = true);
    try {
      final ExportResult result = await _exportService.exportMockupToTempFile(
        designTitle: h.current.title,
        layout: layout,
        backdrop: backdrop,
        schema: tpl.schema,
        bindings: _currentBindings(h.current),
        paletteOverride: h.current.paletteIndex == 0
            ? null
            : _palettePresets[h.current.paletteIndex],
        textColorOverride: h.current.textColorOverride,
        photoShapeOverride: h.current.photoShapeOverride,
        photoBorderWidthOverride: h.current.photoBorderWidthOverride,
        layerOffsets: _layerOffsets,
        orderLinkBar: _validatedOrderLinkBar,
        photoImage: _photoImage,
        applyWatermark: !isPro,
      );
      _showExportSuccess(result);
    } catch (_) {
      _showExportError();
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  void _showExportSuccess(ExportResult result) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Exported ${result.fileName} (${result.pixelWidth}×${result.pixelHeight} px)',
        ),
        action: SnackBarAction(
          label: 'Share',
          onPressed: () => _exportService.shareExport(result),
        ),
      ),
    );
  }

  void _showExportError() {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Export failed. Try again.')),
    );
  }

  void _showExportSheet() {
    final TemplateCatalogItem? tpl = _template;
    final EditorHistory<EditorSnapshot>? h = _history;
    if (tpl == null || h == null) {
      return;
    }
    final bool isPro = ref.read(entitlementProvider).valueOrNull?.isPro ?? false;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext ctx) => _ExportBottomSheet(
        schema: tpl.schema,
        bindings: _currentBindings(h.current),
        paletteOverride: h.current.paletteIndex == 0
            ? null
            : _palettePresets[h.current.paletteIndex],
        textColorOverride: h.current.textColorOverride,
        photoShapeOverride: h.current.photoShapeOverride,
        photoBorderWidthOverride: h.current.photoBorderWidthOverride,
        orderLinkBar: _validatedOrderLinkBar,
        photoImage: _photoImage,
        applyWatermark: !isPro,
        onExportPrint: (ExportFormat fmt) {
          Navigator.of(ctx).pop();
          _exportPrint(fmt);
        },
        onExportMockup: (MockupLayout layout, MockupBackdrop backdrop) {
          Navigator.of(ctx).pop();
          _exportMockup(layout, backdrop);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      Future<void>.microtask(_hydrate);
    }
    final TemplateCatalogItem? tpl = _template;
    final EditorHistory<EditorSnapshot>? h = _history;
    final AppStrings strings = ref.watch(appStringsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(h?.current.title ?? strings.navTemplates),
        actions: <Widget>[
          IconButton(
            tooltip: 'Undo',
            onPressed: (h?.canUndo ?? false)
                ? () => setState(() {
                      h?.undo();
                      _textResetTick++;
                    })
                : null,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Redo',
            onPressed: (h?.canRedo ?? false)
                ? () => setState(() {
                      h?.redo();
                      _textResetTick++;
                    })
                : null,
            icon: const Icon(Icons.redo),
          ),
          IconButton(
            tooltip: 'Save',
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
          ),
          IconButton(
            tooltip: 'Export',
            onPressed: _exporting ? null : _showExportSheet,
            icon: const Icon(Icons.ios_share),
          ),
        ],
      ),
      body: (tpl == null || h == null)
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: <Widget>[
                Expanded(
                  flex: 5,
                  child: Container(
                    width: double.infinity,
                    color: AppTheme.surfaceStage,
                    child: Stack(
                      children: <Widget>[
                        Positioned.fill(
                          child: InteractiveViewer(
                            transformationController: _transformCtrl,
                            panEnabled: !_moveMode,
                            scaleEnabled: true,
                            minScale: 0.6,
                            maxScale: 3.5,
                            boundaryMargin: const EdgeInsets.all(80),
                            onInteractionUpdate: (_) {
                              final double s =
                                  _transformCtrl.value.getMaxScaleOnAxis();
                              if ((s - _zoomScale).abs() > 0.02) {
                                setState(() => _zoomScale = s);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.md,
                                AppSpacing.lg,
                                54,
                              ),
                              child: Center(
                                child: SceneCanvas(
                                  schema: tpl.schema,
                                  bindings: _currentBindings(h.current),
                                  paletteOverride: h.current.paletteIndex == 0
                                      ? null
                                      : _palettePresets[h.current.paletteIndex],
                                  textColorOverride:
                                      h.current.textColorOverride,
                                  photoShapeOverride:
                                      h.current.photoShapeOverride,
                                  photoBorderWidthOverride:
                                      h.current.photoBorderWidthOverride,
                                  layerOffsets: _layerOffsets,
                                  customTextBoxes: _customTextBoxes,
                                  photoImage: _photoImage,
                                  orderLinkBar: _validatedOrderLinkBar,
                                  selectedOrderLinkType: _selectedOrderLinkType,
                                  onTapOrderLink: _handleTapOrderLink,
                                  onSelectOrderLink: (OrderLinkType? t) =>
                                      setState(() => _selectedOrderLinkType = t),
                                  onUpdateOrderLinkRect: _onUpdateOrderLinkRect,
                                  interactiveMove: _moveMode,
                                  selectedLayerIndex: _selectedLayerIndex,
                                  selectedCustomBoxId: _selectedCustomBoxId,
                                  onSelectLayer: (int? idx) => setState(() {
                                    _selectedLayerIndex = idx;
                                    if (idx != null) {
                                      _selectedOrderLinkType = null;
                                    }
                                  }),
                                  onSelectCustomBox: (String? id) => setState(() {
                                    _selectedCustomBoxId = id;
                                    if (id != null) {
                                      _selectedOrderLinkType = null;
                                    }
                                  }),
                                  onDragLayerDelta: _onDragLayerDelta,
                                  onResizeLayerDelta: _onResizeLayerDelta,
                                  onDragCustomBoxDelta: _onDragCustomBoxDelta,
                                  onResizeCustomBoxDelta:
                                      _onResizeCustomBoxDelta,
                                  dpi: 120,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Floating Move/Pan + Zoom toolbar
                        Positioned(
                          left: AppSpacing.sm,
                          right: AppSpacing.sm,
                          bottom: AppSpacing.sm,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xE61E293B),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0x44FFFFFF),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  _StageToolChip(
                                    icon: _moveMode
                                        ? Icons.open_with
                                        : Icons.pan_tool_outlined,
                                    label: _moveMode ? 'Move' : 'Pan',
                                    active: _moveMode,
                                    onTap: () => setState(
                                      () => _moveMode = !_moveMode,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  _StageIconBtn(
                                    icon: Icons.zoom_out,
                                    tooltip: 'Zoom out',
                                    onTap: () => _setZoom(_zoomScale - 0.25),
                                  ),
                                  GestureDetector(
                                    onTap: () => _setZoom(1.0),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      child: Text(
                                        '${(_zoomScale * 100).round()}%',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  _StageIconBtn(
                                    icon: Icons.zoom_in,
                                    tooltip: 'Zoom in',
                                    onTap: () => _setZoom(_zoomScale + 0.25),
                                  ),
                                  if (_layerOffsets.isNotEmpty ||
                                      _linkRects.isNotEmpty) ...<Widget>[
                                    const SizedBox(width: 2),
                                    _StageIconBtn(
                                      icon: Icons.restart_alt,
                                      tooltip: 'Reset positions',
                                      onTap: () => setState(() {
                                        _layerOffsets = <int, LayerOffset>{};
                                        _selectedLayerIndex = null;
                                        _linkRects = <OrderLinkType,
                                            (double, double, double, double)>{};
                                        _selectedOrderLinkType = null;
                                      }),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Container(
                    color: AppTheme.surfaceStage,
                    child: Material(
                      color: AppTheme.surfaceWhite,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadii.sheet),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: <Widget>[
                          const SizedBox(height: AppSpacing.sm),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            child: SegmentedButton<int>(
                              showSelectedIcon: false,
                              segments: const <ButtonSegment<int>>[
                                ButtonSegment<int>(
                                  value: 0,
                                  icon: Icon(Icons.text_fields, size: 17),
                                  label: Text('Text'),
                                ),
                                ButtonSegment<int>(
                                  value: 1,
                                  icon: Icon(Icons.palette_outlined, size: 17),
                                  label: Text('Color'),
                                ),
                                ButtonSegment<int>(
                                  value: 2,
                                  icon: Icon(Icons.photo_outlined, size: 17),
                                  label: Text('Photo'),
                                ),
                                ButtonSegment<int>(
                                  value: 3,
                                  icon: Icon(Icons.link, size: 17),
                                  label: Text('Links'),
                                ),
                              ],
                              selected: <int>{_activeTool},
                              onSelectionChanged: (Set<int> s) {
                                setState(() => _activeTool = s.first);
                              },
                            ),
                          ),
                          const Divider(height: 14),
                          Expanded(
                            child: switch (_activeTool) {
                              0 => _TextToolPanel(
                                  format: tpl.format,
                                  schema: tpl.schema,
                                  snapshot: h.current,
                                  strings: strings,
                                  resetTick: _textResetTick,
                                  customTextBoxes: _customTextBoxes,
                                  onChanged: _updateText,
                                  onAddCustomBox: _addCustomTextBox,
                                  onUpdateCustomBox: _updateCustomTextBox,
                                  onDeleteCustomBox: _deleteCustomTextBox,
                                ),
                              1 => _ColorsToolPanel(
                                  presets: _palettePresets,
                                  selectedIndex: h.current.paletteIndex,
                                  selectedTextColor: h.current.textColorOverride,
                                  onSelect: _selectPalette,
                                  onSelectTextColor: _selectTextColor,
                                ),
                              2 => _PhotoToolPanel(
                                  hasPhoto: _photoImage != null,
                                  selectedShape: h.current.photoShapeOverride,
                                  selectedBorder:
                                      h.current.photoBorderWidthOverride,
                                  onPick: _pickPhoto,
                                  onRemove: () => setState(() {
                                    _photoImage?.dispose();
                                    _photoImage = null;
                                  }),
                                  onSelectShape: _selectPhotoShape,
                                  onSelectBorder: _selectPhotoBorder,
                                ),
                              _ => _LinksToolPanel(
                                  enabled: _showOrderButtons,
                                  style: _linkStyle,
                                  size: _linkSize,
                                  colorMode: _linkColorMode,
                                  customColorHex: _linkCustomColorHex,
                                  websiteUrl: _websiteUrl,
                                  swiggyUrl: _swiggyUrl,
                                  zomatoUrl: _zomatoUrl,
                                  websiteLabel: _websiteLabel,
                                  swiggyLabel: _swiggyLabel,
                                  zomatoLabel: _zomatoLabel,
                                  onToggle: (bool v) =>
                                      setState(() => _showOrderButtons = v),
                                  onStyleChanged: (OrderLinkStyle s) =>
                                      setState(() => _linkStyle = s),
                                  onSizeChanged: (OrderLinkSize sz) =>
                                      setState(() => _linkSize = sz),
                                  onColorModeChanged: (OrderLinkColorMode m) =>
                                      setState(() => _linkColorMode = m),
                                  onCustomColorChanged: (String hex) =>
                                      setState(() {
                                    _linkColorMode = OrderLinkColorMode.custom;
                                    _linkCustomColorHex = hex;
                                  }),
                                  onUrlChanged: (OrderLinkType t, String v) {
                                    setState(() {
                                      switch (t) {
                                        case OrderLinkType.website:
                                          _websiteUrl = v;
                                        case OrderLinkType.swiggy:
                                          _swiggyUrl = v;
                                        case OrderLinkType.zomato:
                                          _zomatoUrl = v;
                                      }
                                      if (OrderLinkValidator.validate(t, v)
                                          is ValidOrderLink) {
                                        _showOrderButtons = true;
                                      }
                                    });
                                  },
                                  onLabelChanged: (OrderLinkType t, String v) {
                                    setState(() {
                                      switch (t) {
                                        case OrderLinkType.website:
                                          _websiteLabel = v;
                                        case OrderLinkType.swiggy:
                                          _swiggyLabel = v;
                                        case OrderLinkType.zomato:
                                          _zomatoLabel = v;
                                      }
                                    });
                                  },
                                ),
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _TextToolPanel extends StatelessWidget {
  const _TextToolPanel({
    required this.format,
    required this.schema,
    required this.snapshot,
    required this.strings,
    required this.resetTick,
    required this.customTextBoxes,
    required this.onChanged,
    required this.onAddCustomBox,
    required this.onUpdateCustomBox,
    required this.onDeleteCustomBox,
  });

  final String format;
  final TemplateSchema schema;
  final EditorSnapshot snapshot;
  final AppStrings strings;
  final int resetTick;
  final List<CustomTextBox> customTextBoxes;
  final void Function(String key, String value) onChanged;
  final VoidCallback onAddCustomBox;
  final void Function(CustomTextBox updated) onUpdateCustomBox;
  final void Function(String boxId) onDeleteCustomBox;

  @override
  Widget build(BuildContext context) {
    final Set<String> usedBinds = <String>{};
    final Map<String, String> fallbacks = <String, String>{};
    for (final TemplateLayer layer in schema.layers) {
      if (layer is TextLayer) {
        usedBinds.add(layer.bind);
        if (layer.fallbackText.isNotEmpty) {
          fallbacks.putIfAbsent(layer.bind, () => layer.fallbackText);
        }
      }
    }

    final bool isCard = format == 'visiting_card';
    final bool isMenu = format == 'menu_card';

    // Strictly restrict visible fields to what belongs to this format AND
    // actually exists on the selected template.
    final Set<String> allowedForFormat = isCard
        ? const <String>{
            'business.name',
            'business.tagline',
            'business.phone',
            'business.address',
            'business.hours',
          }
        : isMenu
            ? const <String>{
                'business.name',
                'business.tagline',
                'business.phone',
                'business.address',
                'business.hours',
                'offer.headline',
                'cta.label',
                'menu.cat1',
                'menu.col1',
                'menu.prices1',
                'menu.cat2',
                'menu.col2',
                'menu.prices2',
                'menu.cat3',
                'menu.col3',
                'menu.prices3',
                'menu.cat4',
                'menu.col4',
                'menu.prices4',
                'menu.item1',
                'menu.item2',
                'menu.item3',
              }
            : const <String>{
                'business.name',
                'business.tagline',
                'business.phone',
                'business.address',
                'business.hours',
                'offer.headline',
                'offer.price',
                'offer.subtext',
                'offer.code',
                'cta.label',
                'menu.item1',
                'menu.item2',
                'menu.item3',
              };

    final List<(String, String, bool)> allFields = <(String, String, bool)>[
      ('business.name', strings.shopNameLabel, false),
      ('business.tagline', strings.taglineLabel, false),
      ('business.phone', strings.phoneLabel, false),
      ('business.address', strings.addressLabel, false),
      ('business.hours', 'Opening hours', false),
      ('offer.headline', strings.offerHeadlineLabel, false),
      ('offer.price', strings.offerPriceLabel, false),
      ('offer.subtext', 'Offer subtext', false),
      ('offer.code', 'Promo code', false),
      ('cta.label', 'Badge / CTA label', false),
      ('menu.cat1', 'Category 1 title', false),
      ('menu.col1', 'Category 1 items (one per line)', true),
      ('menu.prices1', 'Category 1 prices (one per line)', true),
      ('menu.cat2', 'Category 2 title', false),
      ('menu.col2', 'Category 2 items (one per line)', true),
      ('menu.prices2', 'Category 2 prices (one per line)', true),
      ('menu.cat3', 'Category 3 title', false),
      ('menu.col3', 'Category 3 items (one per line)', true),
      ('menu.prices3', 'Category 3 prices (one per line)', true),
      ('menu.cat4', 'Category 4 title', false),
      ('menu.col4', 'Category 4 items (one per line)', true),
      ('menu.prices4', 'Category 4 prices (one per line)', true),
      ('menu.item1', isMenu ? 'Menu item 1' : 'Highlight line 1', false),
      ('menu.item2', isMenu ? 'Menu item 2' : 'Highlight line 2', false),
      ('menu.item3', isMenu ? 'Menu item 3' : 'Highlight line 3', false),
    ];

    final List<(String, String, bool)> visibleFields = allFields
        .where(
          ((String, String, bool) f) =>
              allowedForFormat.contains(f.$1) && usedBinds.contains(f.$1),
        )
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Drag any item on the card in Move mode',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.inkSubtle,
                    ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              onPressed: onAddCustomBox,
              icon: const Icon(Icons.add, size: 17),
              label: const Text('Add Textbox'),
            ),
          ],
        ),
        if (customTextBoxes.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          for (final CustomTextBox box in customTextBoxes)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _CustomTextBoxEditorCard(
                box: box,
                onChanged: onUpdateCustomBox,
                onDelete: () => onDeleteCustomBox(box.id),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.md),
        for (int index = 0; index < visibleFields.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(height: AppSpacing.md),
          Builder(
            builder: (BuildContext context) {
              final (String key, String label, bool multiline) =
                  visibleFields[index];
              final String currentValue =
                  snapshot.texts[key] ?? fallbacks[key] ?? '';
              return TextFormField(
                key: ValueKey<String>('$key-$resetTick'),
                initialValue: currentValue,
                maxLines: multiline ? 5 : 1,
                keyboardType:
                    multiline ? TextInputType.multiline : TextInputType.text,
                textInputAction:
                    multiline ? TextInputAction.newline : TextInputAction.next,
                decoration: InputDecoration(
                  labelText: label,
                  alignLabelWithHint: multiline,
                ),
                onChanged: (String v) => onChanged(key, v),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _StageToolChip extends StatelessWidget {
  const _StageToolChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppTheme.brandIndigo : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageIconBtn extends StatelessWidget {
  const _StageIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
      icon: Icon(icon, size: 17, color: Colors.white),
      onPressed: onTap,
    );
  }
}

class _CustomTextBoxEditorCard extends StatelessWidget {
  const _CustomTextBoxEditorCard({
    required this.box,
    required this.onChanged,
    required this.onDelete,
  });

  final CustomTextBox box;
  final void Function(CustomTextBox updated) onChanged;
  final VoidCallback onDelete;

  static const List<String> _quickColors = <String>[
    '#FFFFFF',
    '#0F172A',
    '#FACC15',
    '#FB923C',
    '#EF4444',
    '#10B981',
    '#38BDF8',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppTheme.brandIndigoSoft,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppTheme.brandIndigoBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TextFormField(
                  key: ValueKey<String>(box.id),
                  initialValue: box.text,
                  decoration: const InputDecoration(
                    labelText: 'Extra Textbox (drag on card)',
                    isDense: true,
                  ),
                  onChanged: (String v) => onChanged(box.copyWith(text: v)),
                ),
              ),
              IconButton(
                tooltip: 'Delete textbox',
                icon: const Icon(Icons.delete_outline, color: AppTheme.danger),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              for (final String hex in _quickColors)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => onChanged(box.copyWith(colorHex: hex)),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: Color(
                          0xFF000000 | ContrastResolver.parseHexColor(hex),
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: box.colorHex == hex
                              ? AppTheme.brandIndigo
                              : AppTheme.borderStrong,
                          width: box.colorHex == hex ? 2.5 : 1,
                        ),
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              IconButton(
                tooltip: 'Smaller',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.text_decrease, size: 17),
                onPressed: () =>
                    onChanged(box.copyWith(fontSizeFrac: box.fontSizeFrac - 0.01)),
              ),
              IconButton(
                tooltip: 'Larger',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.text_increase, size: 17),
                onPressed: () =>
                    onChanged(box.copyWith(fontSizeFrac: box.fontSizeFrac + 0.01)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ColorsToolPanel extends StatelessWidget {
  const _ColorsToolPanel({
    required this.presets,
    required this.selectedIndex,
    required this.selectedTextColor,
    required this.onSelect,
    required this.onSelectTextColor,
  });

  final List<ColorPalette> presets;
  final int selectedIndex;
  final String? selectedTextColor;
  final void Function(int index) onSelect;
  final void Function(String? hex) onSelectTextColor;

  static const List<(String?, String, int)> _textSwatches =
      <(String?, String, int)>[
    (null, 'Auto', 0xFF64748B),
    ('#FFFFFF', 'White', 0xFFFFFFFF),
    ('#0F172A', 'Black', 0xFF0F172A),
    ('#FACC15', 'Gold', 0xFFFACC15),
    ('#FB923C', 'Orange', 0xFFFB923C),
    ('#EF4444', 'Red', 0xFFEF4444),
    ('#10B981', 'Green', 0xFF10B981),
    ('#38BDF8', 'Sky', 0xFF38BDF8),
    ('#4338CA', 'Indigo', 0xFF4338CA),
    ('#EC4899', 'Pink', 0xFFEC4899),
    ('#FEF3C7', 'Cream', 0xFFFEF3C7),
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        Text(
          'Card / Theme Palette',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: presets.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) {
              final ColorPalette p = presets[index];
              final bool selected = index == selectedIndex;
              return InkWell(
                borderRadius: BorderRadius.circular(AppRadii.control),
                onTap: () => onSelect(index),
                child: Container(
                  width: 76,
                  padding: const EdgeInsets.all(AppSpacing.xs + 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(
                      color: selected
                          ? AppTheme.brandIndigo
                          : AppTheme.borderStrong,
                      width: selected ? 2.5 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Container(
                        height: 32,
                        decoration: BoxDecoration(
                          color: Color(
                            0xFF000000 |
                                ContrastResolver.parseHexColor(p.primary),
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Container(
                        height: 14,
                        decoration: BoxDecoration(
                          color: Color(
                            0xFF000000 |
                                ContrastResolver.parseHexColor(p.accent),
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Text Color',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 58,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _textSwatches.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) {
              final (String? hex, String label, int colorValue) =
                  _textSwatches[index];
              final bool active = hex == selectedTextColor;
              return InkWell(
                borderRadius: BorderRadius.circular(AppRadii.control),
                onTap: () => onSelectTextColor(hex),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Color(colorValue),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active
                              ? AppTheme.brandIndigo
                              : AppTheme.borderStrong,
                          width: active ? 3 : 1.2,
                        ),
                      ),
                      child: hex == null
                          ? const Icon(
                              Icons.auto_fix_high,
                              size: 16,
                              color: Colors.white,
                            )
                          : (active
                              ? Icon(
                                  Icons.check,
                                  size: 16,
                                  color: hex == '#FFFFFF' ||
                                          hex == '#FEF3C7' ||
                                          hex == '#FACC15'
                                      ? const Color(0xFF0F172A)
                                      : Colors.white,
                                )
                              : null),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            active ? FontWeight.w700 : FontWeight.w500,
                        color: active
                            ? AppTheme.brandIndigoDeep
                            : AppTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PhotoToolPanel extends StatelessWidget {
  const _PhotoToolPanel({
    required this.hasPhoto,
    required this.selectedShape,
    required this.selectedBorder,
    required this.onPick,
    required this.onRemove,
    required this.onSelectShape,
    required this.onSelectBorder,
  });

  final bool hasPhoto;
  final ShapeKind? selectedShape;
  final double? selectedBorder;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final void Function(ShapeKind? shape) onSelectShape;
  final void Function(double? widthFrac) onSelectBorder;

  static const List<(ShapeKind?, String, IconData)> _shapeOptions =
      <(ShapeKind?, String, IconData)>[
    (null, 'Default', Icons.auto_fix_high_outlined),
    (ShapeKind.circle, 'Round', Icons.circle_outlined),
    (ShapeKind.rounded, 'Rounded', Icons.rounded_corner),
    (ShapeKind.rect, 'Square', Icons.crop_square),
    (ShapeKind.diamond, 'Diamond', Icons.diamond_outlined),
    (ShapeKind.hexagon, 'Hexagon', Icons.hexagon_outlined),
    (ShapeKind.arch, 'Arch', Icons.door_front_door_outlined),
    (ShapeKind.pill, 'Pill', Icons.stadium_outlined),
    (ShapeKind.starburst, 'Burst', Icons.new_releases_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: const Text('Pick Photo'),
              ),
            ),
            if (hasPhoto) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Remove'),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Photo Shape',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _shapeOptions.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) {
              final (ShapeKind? shape, String label, IconData icon) =
                  _shapeOptions[index];
              final bool active = shape == selectedShape;
              return InkWell(
                borderRadius: BorderRadius.circular(AppRadii.control),
                onTap: () => onSelectShape(shape),
                child: Container(
                  width: 68,
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: active
                        ? AppTheme.brandIndigoSoft
                        : AppTheme.surfaceWhite,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(
                      color: active
                          ? AppTheme.brandIndigo
                          : AppTheme.borderStrong,
                      width: active ? 1.8 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        icon,
                        size: 22,
                        color: active
                            ? AppTheme.brandIndigo
                            : AppTheme.inkSecondary,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                          color: active
                              ? AppTheme.brandIndigoDeep
                              : AppTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Accent Frame Border',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          children: <Widget>[
            ChoiceChip(
              label: const Text('Template'),
              selected: selectedBorder == null,
              onSelected: (_) => onSelectBorder(null),
            ),
            ChoiceChip(
              label: const Text('None'),
              selected: selectedBorder == 0.0,
              onSelected: (_) => onSelectBorder(0.0),
            ),
            ChoiceChip(
              label: const Text('Thin'),
              selected: selectedBorder == 0.03,
              onSelected: (_) => onSelectBorder(0.03),
            ),
            ChoiceChip(
              label: const Text('Bold'),
              selected: selectedBorder == 0.065,
              onSelected: (_) => onSelectBorder(0.065),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'JPEG / PNG / WebP max 10 MB. SVG blocked; GPS/EXIF stripped server-side on cloud upload.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppTheme.inkSubtle,
          ),
        ),
      ],
    );
  }
}

class _ExportBottomSheet extends StatefulWidget {
  const _ExportBottomSheet({
    required this.schema,
    required this.bindings,
    required this.paletteOverride,
    required this.textColorOverride,
    required this.photoShapeOverride,
    required this.photoBorderWidthOverride,
    required this.orderLinkBar,
    required this.photoImage,
    required this.applyWatermark,
    required this.onExportPrint,
    required this.onExportMockup,
  });

  final TemplateSchema schema;
  final TemplateBindings bindings;
  final ColorPalette? paletteOverride;
  final String? textColorOverride;
  final ShapeKind? photoShapeOverride;
  final double? photoBorderWidthOverride;
  final OrderLinkBarConfig orderLinkBar;
  final ui.Image? photoImage;
  final bool applyWatermark;
  final void Function(ExportFormat format) onExportPrint;
  final void Function(MockupLayout layout, MockupBackdrop backdrop)
      onExportMockup;

  @override
  State<_ExportBottomSheet> createState() => _ExportBottomSheetState();
}

class _ExportBottomSheetState extends State<_ExportBottomSheet> {
  int _mode = 1; // 0 = Print 300 DPI, 1 = Mockup Flat-Lay
  MockupLayout _layout = MockupLayout.stackedPair;
  MockupBackdrop _backdrop = MockupBackdrop.studioPaper;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final RenderScene backScene = SceneBuilder.build(
      schema: widget.schema,
      bindings: widget.bindings,
      measurer: const FlutterTextMeasurer(),
      paletteOverride: widget.paletteOverride,
      textColorOverride: widget.textColorOverride,
      photoShapeOverride: widget.photoShapeOverride,
      photoBorderWidthOverride: widget.photoBorderWidthOverride,
      emitImagePlaceholders: true,
      dpi: 96,
    );
    final RenderScene frontScene = buildCompanionFrontScene(
      schema: widget.schema,
      bindings: widget.bindings,
      paletteOverride: widget.paletteOverride,
      textColorOverride: widget.textColorOverride,
      photoShapeOverride: widget.photoShapeOverride,
      photoBorderWidthOverride: widget.photoBorderWidthOverride,
      dpi: 96,
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Export Design', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<int>(
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(
                  value: 0,
                  icon: Icon(Icons.print_outlined, size: 18),
                  label: Text('Print (300 DPI)'),
                ),
                ButtonSegment<int>(
                  value: 1,
                  icon: Icon(Icons.layers_outlined, size: 18),
                  label: Text('Mockup Flat-Lay'),
                ),
              ],
              selected: <int>{_mode},
              onSelectionChanged: (Set<int> s) {
                setState(() => _mode = s.first);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_mode == 0) ...<Widget>[
              Text(
                'Exact trim + bleed dimensions. Export as PDF to keep bottom Swiggy / Zomato / Website buttons clickable.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton.icon(
                onPressed: () => widget.onExportPrint(ExportFormat.png),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Export 300 DPI PNG'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: () => widget.onExportPrint(ExportFormat.pdf),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Export Print PDF (300 DPI raster)'),
              ),
            ] else ...<Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.control + 4),
                child: AspectRatio(
                  aspectRatio: _layout == MockupLayout.singleHero ? 1 : 4 / 3,
                  child: CustomPaint(
                    painter: MockupPreviewPainter(
                      frontScene: frontScene,
                      backScene: backScene,
                      layout: _layout,
                      backdrop: _backdrop,
                      linkPalette: widget.paletteOverride ?? widget.schema.colors,
                      orderLinkBar: widget.orderLinkBar,
                      photoImage: widget.photoImage,
                      applyWatermark: widget.applyWatermark,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Layout',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: MockupLayout.values
                    .map(
                      (MockupLayout l) => ChoiceChip(
                        label: Text(l.label),
                        selected: l == _layout,
                        onSelected: (_) => setState(() => _layout = l),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Background',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: MockupBackdrop.values
                    .map(
                      (MockupBackdrop b) => ChoiceChip(
                        label: Text(b.label),
                        selected: b == _backdrop,
                        onSelected: (_) => setState(() => _backdrop = b),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton.icon(
                onPressed: () => widget.onExportMockup(_layout, _backdrop),
                icon: const Icon(Icons.download_outlined),
                label: Text(
                  _layout == MockupLayout.singleHero
                      ? 'Export Full-Quality PNG (1600×1600)'
                      : 'Export Full-Quality PNG (1920×1440)',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LinksToolPanel extends StatelessWidget {
  const _LinksToolPanel({
    required this.enabled,
    required this.style,
    required this.size,
    required this.colorMode,
    required this.customColorHex,
    required this.websiteUrl,
    required this.swiggyUrl,
    required this.zomatoUrl,
    required this.websiteLabel,
    required this.swiggyLabel,
    required this.zomatoLabel,
    required this.onToggle,
    required this.onStyleChanged,
    required this.onSizeChanged,
    required this.onColorModeChanged,
    required this.onCustomColorChanged,
    required this.onUrlChanged,
    required this.onLabelChanged,
  });

  final bool enabled;
  final OrderLinkStyle style;
  final OrderLinkSize size;
  final OrderLinkColorMode colorMode;
  final String? customColorHex;
  final String websiteUrl;
  final String swiggyUrl;
  final String zomatoUrl;
  final String websiteLabel;
  final String swiggyLabel;
  final String zomatoLabel;
  final void Function(bool value) onToggle;
  final void Function(OrderLinkStyle style) onStyleChanged;
  final void Function(OrderLinkSize size) onSizeChanged;
  final void Function(OrderLinkColorMode mode) onColorModeChanged;
  final void Function(String hex) onCustomColorChanged;
  final void Function(OrderLinkType type, String value) onUrlChanged;
  final void Function(OrderLinkType type, String value) onLabelChanged;

  static const List<String> _buttonColorSwatches = <String>[
    '#FACC15',
    '#FFFFFF',
    '#0F172A',
    '#FC8019',
    '#E23744',
    '#10B981',
    '#38BDF8',
    '#4338CA',
    '#EC4899',
  ];

  String? _errorFor(OrderLinkType type, String raw) {
    if (raw.trim().isEmpty) {
      return null;
    }
    final OrderLinkValidation res = OrderLinkValidator.validate(type, raw);
    return res is InvalidOrderLink ? res.reason : null;
  }

  Widget _buildLinkEntry({
    required OrderLinkType type,
    required String urlValue,
    required String labelValue,
    required String urlHint,
    required String labelHint,
    required IconData icon,
    required Color iconColor,
  }) {
    final bool isValid = urlValue.trim().isNotEmpty &&
        OrderLinkValidator.validate(type, urlValue) is ValidOrderLink;
    final bool labelLooksLikeUrl = labelValue.trim().startsWith('http://') ||
        labelValue.trim().startsWith('https://');

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: isValid ? AppTheme.successSoft : AppTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(
          color: isValid ? const Color(0xFF6EE7B7) : AppTheme.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: iconColor, size: 17),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  type.name.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: iconColor,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              if (isValid)
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.check_circle, size: 14, color: AppTheme.success),
                    SizedBox(width: 3),
                    Text(
                      'Live on card',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.success,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            key: ValueKey<String>('link_${type.name}'),
            initialValue: urlValue,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: '1. Paste URL ($urlHint)',
              isDense: true,
              errorText: _errorFor(type, urlValue),
            ),
            onChanged: (String v) => onUrlChanged(type, v),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          TextFormField(
            key: ValueKey<String>('label_${type.name}'),
            initialValue: labelValue,
            maxLength: OrderLink.maxLabelLength,
            decoration: InputDecoration(
              labelText: '2. Display text (optional)',
              hintText: labelHint,
              isDense: true,
              counterText: '',
              errorText: labelLooksLikeUrl
                  ? 'Paste URLs in box #1 above, not Display text.'
                  : null,
            ),
            onChanged: (String v) => onLabelChanged(type, v),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Show link bar on bottom (all templates)',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            'Clickable redirect inside PDF & live preview; visual on PNG & Mockup.',
            style: TextStyle(fontSize: 11),
          ),
          value: enabled,
          onChanged: onToggle,
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Style',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    children: OrderLinkStyle.values
                        .map(
                          (OrderLinkStyle s) => ChoiceChip(
                            label: Text(s.label, style: const TextStyle(fontSize: 12)),
                            selected: s == style,
                            onSelected: (_) => onStyleChanged(s),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Size',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          children: OrderLinkSize.values
              .map(
                (OrderLinkSize sz) => ChoiceChip(
                  label: Text(sz.label, style: const TextStyle(fontSize: 12)),
                  selected: sz == size,
                  onSelected: (_) => onSizeChanged(sz),
                ),
              )
              .toList(growable: false),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Button Color (drag bar anywhere in Move mode)',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            ChoiceChip(
              label: const Text('Match Card', style: TextStyle(fontSize: 11)),
              selected: colorMode == OrderLinkColorMode.matchCard,
              onSelected: (_) =>
                  onColorModeChanged(OrderLinkColorMode.matchCard),
            ),
            ChoiceChip(
              label: const Text('Brand', style: TextStyle(fontSize: 11)),
              selected: colorMode == OrderLinkColorMode.brand,
              onSelected: (_) => onColorModeChanged(OrderLinkColorMode.brand),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 28,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _buttonColorSwatches.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (BuildContext context, int index) {
              final String hex = _buttonColorSwatches[index];
              final bool active = colorMode == OrderLinkColorMode.custom &&
                  customColorHex == hex;
              return GestureDetector(
                onTap: () => onCustomColorChanged(hex),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: Color(
                      0xFF000000 | ContrastResolver.parseHexColor(hex),
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active
                          ? AppTheme.brandIndigo
                          : AppTheme.borderStrong,
                      width: active ? 2.5 : 1.2,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildLinkEntry(
          type: OrderLinkType.swiggy,
          urlValue: swiggyUrl,
          labelValue: swiggyLabel,
          urlHint: 'https://www.swiggy.com/...',
          labelHint: 'e.g. Order on Swiggy',
          icon: Icons.delivery_dining,
          iconColor: const Color(0xFFFC8019),
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildLinkEntry(
          type: OrderLinkType.zomato,
          urlValue: zomatoUrl,
          labelValue: zomatoLabel,
          urlHint: 'https://www.zomato.com/...',
          labelHint: 'e.g. Order on Zomato',
          icon: Icons.fastfood_outlined,
          iconColor: const Color(0xFFE23744),
        ),
        const SizedBox(height: AppSpacing.sm),
        _buildLinkEntry(
          type: OrderLinkType.website,
          urlValue: websiteUrl,
          labelValue: websiteLabel,
          urlHint: 'https://yourshop.com',
          labelHint: 'e.g. Visit Website',
          icon: Icons.language,
          iconColor: AppTheme.brandIndigo,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Only secure https:// links are accepted (Swiggy/Zomato domains verified).',
          style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.inkSubtle),
        ),
      ],
    );
  }
}
