import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals, mapEquals;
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
import 'custom_photo_box.dart';
import 'custom_textbox.dart';
import 'editor_history.dart';
import 'editor_state_codec.dart';
import 'photo_store.dart';

/// Immutable snapshot tracked inside the editor's undo/redo stack.
/// Captures text, colors, photo frames, positions/sizes, custom textboxes,
/// link button config/positions, and picked-photo token IDs so Undo/Redo works
/// across every editing action.
class EditorSnapshot {
  const EditorSnapshot({
    required this.title,
    required this.texts,
    required this.paletteIndex,
    this.textColorOverride,
    this.layerTextColors = const <int, String>{},
    this.photoShapeOverride,
    this.photoBorderWidthOverride,
    this.photoTransforms = const <String, PhotoTransform>{},
    this.layerOffsets = const <int, LayerOffset>{},
    this.customTextBoxes = const <CustomTextBox>[],
    this.customPhotoBoxes = const <CustomPhotoBox>[],
    this.photoTokens = const <String, int>{},
    this.showOrderButtons = false,
    this.linkStyle = OrderLinkStyle.button,
    this.linkShape = OrderLinkShape.pill,
    this.linkSize = OrderLinkSize.medium,
    this.linkColorMode = OrderLinkColorMode.matchCard,
    this.linkCustomColorHex,
    this.websiteUrl = '',
    this.swiggyUrl = '',
    this.zomatoUrl = '',
    this.websiteLabel = '',
    this.swiggyLabel = '',
    this.zomatoLabel = '',
    this.linkRects = const <OrderLinkType, (double, double, double, double)>{},
  });

  final String title;
  final Map<String, String> texts;
  final int paletteIndex;
  final String? textColorOverride;
  final Map<int, String> layerTextColors;
  final ShapeKind? photoShapeOverride;
  final double? photoBorderWidthOverride;
  final Map<String, PhotoTransform> photoTransforms;
  final Map<int, LayerOffset> layerOffsets;
  final List<CustomTextBox> customTextBoxes;
  final List<CustomPhotoBox> customPhotoBoxes;
  final Map<String, int> photoTokens;
  final bool showOrderButtons;
  final OrderLinkStyle linkStyle;
  final OrderLinkShape linkShape;
  final OrderLinkSize linkSize;
  final OrderLinkColorMode linkColorMode;
  final String? linkCustomColorHex;
  final String websiteUrl;
  final String swiggyUrl;
  final String zomatoUrl;
  final String websiteLabel;
  final String swiggyLabel;
  final String zomatoLabel;
  final Map<OrderLinkType, (double, double, double, double)> linkRects;

  EditorSnapshot copyWith({
    String? title,
    Map<String, String>? texts,
    int? paletteIndex,
    String? textColorOverride,
    bool clearTextColor = false,
    Map<int, String>? layerTextColors,
    ShapeKind? photoShapeOverride,
    bool clearPhotoShape = false,
    double? photoBorderWidthOverride,
    bool clearPhotoBorder = false,
    Map<String, PhotoTransform>? photoTransforms,
    Map<int, LayerOffset>? layerOffsets,
    List<CustomTextBox>? customTextBoxes,
    List<CustomPhotoBox>? customPhotoBoxes,
    Map<String, int>? photoTokens,
    bool? showOrderButtons,
    OrderLinkStyle? linkStyle,
    OrderLinkShape? linkShape,
    OrderLinkSize? linkSize,
    OrderLinkColorMode? linkColorMode,
    String? linkCustomColorHex,
    bool clearLinkCustomColor = false,
    String? websiteUrl,
    String? swiggyUrl,
    String? zomatoUrl,
    String? websiteLabel,
    String? swiggyLabel,
    String? zomatoLabel,
    Map<OrderLinkType, (double, double, double, double)>? linkRects,
  }) {
    return EditorSnapshot(
      title: title ?? this.title,
      texts: texts ?? this.texts,
      paletteIndex: paletteIndex ?? this.paletteIndex,
      textColorOverride:
          clearTextColor ? null : (textColorOverride ?? this.textColorOverride),
      layerTextColors: layerTextColors ?? this.layerTextColors,
      photoShapeOverride:
          clearPhotoShape ? null : (photoShapeOverride ?? this.photoShapeOverride),
      photoBorderWidthOverride: clearPhotoBorder
          ? null
          : (photoBorderWidthOverride ?? this.photoBorderWidthOverride),
      photoTransforms: photoTransforms ?? this.photoTransforms,
      layerOffsets: layerOffsets ?? this.layerOffsets,
      customTextBoxes: customTextBoxes ?? this.customTextBoxes,
      customPhotoBoxes: customPhotoBoxes ?? this.customPhotoBoxes,
      photoTokens: photoTokens ?? this.photoTokens,
      showOrderButtons: showOrderButtons ?? this.showOrderButtons,
      linkStyle: linkStyle ?? this.linkStyle,
      linkShape: linkShape ?? this.linkShape,
      linkSize: linkSize ?? this.linkSize,
      linkColorMode: linkColorMode ?? this.linkColorMode,
      linkCustomColorHex: clearLinkCustomColor
          ? null
          : (linkCustomColorHex ?? this.linkCustomColorHex),
      websiteUrl: websiteUrl ?? this.websiteUrl,
      swiggyUrl: swiggyUrl ?? this.swiggyUrl,
      zomatoUrl: zomatoUrl ?? this.zomatoUrl,
      websiteLabel: websiteLabel ?? this.websiteLabel,
      swiggyLabel: swiggyLabel ?? this.swiggyLabel,
      zomatoLabel: zomatoLabel ?? this.zomatoLabel,
      linkRects: linkRects ?? this.linkRects,
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! EditorSnapshot) {
      return false;
    }
    return other.title == title &&
        other.paletteIndex == paletteIndex &&
        other.textColorOverride == textColorOverride &&
        other.photoShapeOverride == photoShapeOverride &&
        other.photoBorderWidthOverride == photoBorderWidthOverride &&
        other.showOrderButtons == showOrderButtons &&
        other.linkStyle == linkStyle &&
        other.linkShape == linkShape &&
        other.linkSize == linkSize &&
        other.linkColorMode == linkColorMode &&
        other.linkCustomColorHex == linkCustomColorHex &&
        other.websiteUrl == websiteUrl &&
        other.swiggyUrl == swiggyUrl &&
        other.zomatoUrl == zomatoUrl &&
        other.websiteLabel == websiteLabel &&
        other.swiggyLabel == swiggyLabel &&
        other.zomatoLabel == zomatoLabel &&
        mapEquals(other.texts, texts) &&
        mapEquals(other.layerTextColors, layerTextColors) &&
        mapEquals(other.photoTransforms, photoTransforms) &&
        mapEquals(other.layerOffsets, layerOffsets) &&
        listEquals(other.customTextBoxes, customTextBoxes) &&
        listEquals(other.customPhotoBoxes, customPhotoBoxes) &&
        mapEquals(other.photoTokens, photoTokens) &&
        mapEquals(other.linkRects, linkRects);
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        title,
        paletteIndex,
        textColorOverride,
        photoShapeOverride,
        photoBorderWidthOverride,
        texts.length,
        layerTextColors.length,
        photoTransforms.length,
        layerOffsets.length,
        customTextBoxes.length,
        customPhotoBoxes.length,
        photoTokens.length,
        showOrderButtons,
        linkStyle,
        linkShape,
        linkSize,
        linkColorMode,
        linkCustomColorHex,
        websiteUrl,
        swiggyUrl,
        zomatoUrl,
        websiteLabel,
        swiggyLabel,
        zomatoLabel,
        linkRects.length,
      ]);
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

class _EditorScreenState extends ConsumerState<EditorScreen>
    with WidgetsBindingObserver {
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
  // Retained decoded photos keyed by monotonic token so Undo/Redo restores
  // replaced or removed photos instantaneously (disposed on exit).
  final Map<int, ui.Image> _photoArchive = <int, ui.Image>{};
  final Map<int, Uint8List> _photoBytesArchive = <int, Uint8List>{};
  int _nextPhotoToken = 1;
  String _activePhotoBind = 'photo';
  EditorSnapshot? _savedSnapshot;
  bool _allowPop = false;
  bool _leaveDialogOpen = false;
  bool _leftAppWithUnsaved = false;
  bool _pickingPhoto = false;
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
  final Set<int> _activePointers = <int>{};
  final Map<int, Offset> _pointerPositions = <int, Offset>{};
  double? _lastPinchDist;
  bool _moveMode = true;
  double _zoomScale = 1.0;

  bool get _hasSelectedScalableItem =>
      _moveMode &&
      (_selectedLayerIndex != null ||
          _selectedCustomBoxId != null ||
          _selectedCustomPhotoId != null ||
          _selectedOrderLinkType != null);
  Map<int, LayerOffset> _layerOffsets = <int, LayerOffset>{};
  List<CustomTextBox> _customTextBoxes = <CustomTextBox>[];
  List<CustomPhotoBox> _customPhotoBoxes = <CustomPhotoBox>[];
  int? _selectedLayerIndex;
  String? _selectedCustomBoxId;
  String? _selectedCustomPhotoId;

  // Coalescing trackers for word/drag-level Undo instead of 1-char / 1-px steps.
  String? _lastCoalesceKey;
  DateTime? _lastCoalesceAt;

  List<String> get _imageSlotBinds {
    final TemplateCatalogItem? tpl = _template;
    if (tpl == null) {
      return const <String>['photo'];
    }
    final List<String> binds = <String>[];
    for (final TemplateLayer layer in tpl.schema.layers) {
      if (layer is ImageLayer && !binds.contains(layer.bind)) {
        binds.add(layer.bind);
      }
    }
    return binds.isEmpty ? const <String>['photo'] : binds;
  }

  Map<String, ui.Image> _activePhotoMap(EditorSnapshot snap) {
    final Map<String, ui.Image> map = <String, ui.Image>{};
    for (final MapEntry<String, int> e in snap.photoTokens.entries) {
      final ui.Image? img = _photoArchive[e.value];
      if (img != null) {
        map[e.key] = img;
      }
    }
    return map;
  }

  EditorSnapshot _snapshotWithRuntimeState(EditorSnapshot base) {
    return base.copyWith(
      layerOffsets: Map<int, LayerOffset>.unmodifiable(_layerOffsets),
      customTextBoxes: List<CustomTextBox>.unmodifiable(_customTextBoxes),
      customPhotoBoxes: List<CustomPhotoBox>.unmodifiable(_customPhotoBoxes),
      showOrderButtons: _showOrderButtons,
      linkStyle: _linkStyle,
      linkShape: _linkShape,
      linkSize: _linkSize,
      linkColorMode: _linkColorMode,
      linkCustomColorHex: _linkCustomColorHex,
      clearLinkCustomColor: _linkCustomColorHex == null,
      websiteUrl: _websiteUrl,
      swiggyUrl: _swiggyUrl,
      zomatoUrl: _zomatoUrl,
      websiteLabel: _websiteLabel,
      swiggyLabel: _swiggyLabel,
      zomatoLabel: _zomatoLabel,
      linkRects:
          Map<OrderLinkType, (double, double, double, double)>.unmodifiable(
        _linkRects,
      ),
    );
  }

  void _restoreRuntimeFromSnapshot(EditorSnapshot snap) {
    _layerOffsets = Map<int, LayerOffset>.from(snap.layerOffsets);
    _customTextBoxes = List<CustomTextBox>.from(snap.customTextBoxes);
    _customPhotoBoxes = List<CustomPhotoBox>.from(snap.customPhotoBoxes);
    _showOrderButtons = snap.showOrderButtons;
    _linkStyle = snap.linkStyle;
    _linkShape = snap.linkShape;
    _linkSize = snap.linkSize;
    _linkColorMode = snap.linkColorMode;
    _linkCustomColorHex = snap.linkCustomColorHex;
    _websiteUrl = snap.websiteUrl;
    _swiggyUrl = snap.swiggyUrl;
    _zomatoUrl = snap.zomatoUrl;
    _websiteLabel = snap.websiteLabel;
    _swiggyLabel = snap.swiggyLabel;
    _zomatoLabel = snap.zomatoLabel;
    _linkRects =
        Map<OrderLinkType, (double, double, double, double)>.from(snap.linkRects);
    _selectedLayerIndex = null;
    _selectedCustomBoxId = null;
    _selectedCustomPhotoId = null;
    _selectedOrderLinkType = null;
  }

  void _commitHistory(
    EditorSnapshot next, {
    String? coalesceKey,
    Duration window = const Duration(milliseconds: 700),
  }) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    final DateTime now = DateTime.now();
    final bool shouldCoalesce = coalesceKey != null &&
        _lastCoalesceKey == coalesceKey &&
        _lastCoalesceAt != null &&
        now.difference(_lastCoalesceAt!) <= window;
    if (shouldCoalesce) {
      h.replaceCurrent(next);
    } else {
      h.push(next);
    }
    _lastCoalesceKey = coalesceKey;
    _lastCoalesceAt = now;
  }

  void _undo() {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null || !h.canUndo) {
      return;
    }
    final EditorSnapshot? prev = h.undo();
    if (prev == null) {
      return;
    }
    _lastCoalesceKey = null;
    _lastCoalesceAt = null;
    setState(() {
      _restoreRuntimeFromSnapshot(prev);
      _textResetTick++;
    });
  }

  void _redo() {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null || !h.canRedo) {
      return;
    }
    final EditorSnapshot? next = h.redo();
    if (next == null) {
      return;
    }
    _lastCoalesceKey = null;
    _lastCoalesceAt = null;
    setState(() {
      _restoreRuntimeFromSnapshot(next);
      _textResetTick++;
    });
  }

  void _setZoom(double target) {
    final double clamped = target.clamp(0.6, 3.5);
    setState(() {
      _zoomScale = clamped;
      _transformCtrl.value = Matrix4.identity()
        ..scaleByDouble(clamped, clamped, 1.0, 1.0);
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedLayerIndex = null;
      _selectedCustomBoxId = null;
      _selectedCustomPhotoId = null;
      _selectedOrderLinkType = null;
      _lastPinchDist = null;
    });
  }

  /// Smoothly scales whichever text, photo frame, extra box, or order link
  /// button is currently selected using a two-finger pinch ratio.
  void _scaleSelectedItem(double ratio) {
    final EditorHistory<EditorSnapshot>? h = _history;
    final TemplateCatalogItem? tpl = _template;
    if (h == null || tpl == null || !ratio.isFinite) {
      return;
    }
    final double factor = ratio.clamp(0.86, 1.16);
    if ((factor - 1.0).abs() < 0.004) {
      return;
    }

    if (_selectedCustomPhotoId != null) {
      final CustomPhotoBox? box = _findCustomPhoto(_selectedCustomPhotoId!);
      if (box != null) {
        _updateCustomPhotoBox(
          box.copyWith(w: box.w * factor, h: box.h * factor),
          coalesceKey: 'pinch_ep_${box.id}',
        );
      }
      return;
    }

    if (_selectedCustomBoxId != null) {
      final String id = _selectedCustomBoxId!;
      setState(() {
        _customTextBoxes = _customTextBoxes
            .map(
              (CustomTextBox b) => b.id == id
                  ? b.copyWith(fontSizeFrac: b.fontSizeFrac * factor)
                  : b,
            )
            .toList(growable: false);
        _commitHistory(
          _snapshotWithRuntimeState(h.current),
          coalesceKey: 'pinch_tb_$id',
          window: const Duration(milliseconds: 500),
        );
      });
      return;
    }

    if (_selectedOrderLinkType != null) {
      final OrderLinkType t = _selectedOrderLinkType!;
      final OrderLinkBarConfig bar = _validatedOrderLinkBar;
      final int idx = bar.links.indexWhere((OrderLink l) => l.type == t);
      if (idx >= 0) {
        final OrderLink link = bar.links[idx];
        final double oldW = link.wFrac ??
            (_linkRects[t]?.$3 ?? (bar.links.length == 1 ? 0.92 : 0.44));
        final double oldH = link.hFrac ??
            (_linkRects[t]?.$4 ?? bar.size.barHeightFrac);
        final double oldX = link.xFrac ??
            (_linkRects[t]?.$1 ?? ((1.0 - oldW) / 2));
        final double oldY = link.yFrac ??
            (_linkRects[t]?.$2 ?? (1.0 - oldH - 0.024));
        final double newW = (oldW * factor).clamp(0.14, 0.98);
        final double newH = (oldH * factor).clamp(0.04, 0.45);
        final double newX = (oldX - ((newW - oldW) / 2)).clamp(0.0, 1.0 - newW);
        final double newY = (oldY - ((newH - oldH) / 2)).clamp(0.0, 1.0 - newH);
        _onUpdateOrderLinkRect(t, newX, newY, newW, newH);
      }
      return;
    }

    if (_selectedLayerIndex != null) {
      final int idx = _selectedLayerIndex!;
      if (idx < 0 || idx >= tpl.schema.layers.length) {
        return;
      }
      final TemplateLayer layer = tpl.schema.layers[idx];
      final FractionalBox baseBox;
      if (layer is TextLayer) {
        baseBox = layer.box;
      } else if (layer is ImageLayer) {
        baseBox = layer.box;
      } else {
        return;
      }
      final LayerOffset cur = _layerOffsets[idx] ?? LayerOffset.zero;
      final double curW = (baseBox.w + cur.dw).clamp(0.06, 1.2);
      final double curH = (baseBox.h + cur.dh).clamp(0.05, 1.2);
      final double nextW = (curW * factor).clamp(0.06, 1.2);
      final double nextH = (curH * factor).clamp(0.05, 1.2);
      final double dw = nextW - baseBox.w;
      final double dh = nextH - baseBox.h;
      final double dx = cur.dx - ((nextW - curW) / 2);
      final double dy = cur.dy - ((nextH - curH) / 2);
      final LayerOffset updated =
          LayerOffset(dx: dx, dy: dy, dw: dw, dh: dh).clamped();
      setState(() {
        _layerOffsets = Map<int, LayerOffset>.from(_layerOffsets)
          ..[idx] = updated;
        _commitHistory(
          _snapshotWithRuntimeState(h.current),
          coalesceKey: 'pinch_layer_$idx',
          window: const Duration(milliseconds: 500),
        );
      });
    }
  }

  void _onDragLayerDelta(int layerIndex, double dxFrac, double dyFrac) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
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
      _commitHistory(
        _snapshotWithRuntimeState(h.current),
        coalesceKey: 'drag_layer_$layerIndex',
        window: const Duration(milliseconds: 500),
      );
    });
  }

  void _onResizeLayerDelta(
    int layerIndex,
    double dxFrac,
    double dyFrac,
    double dwFrac,
    double dhFrac,
  ) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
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
      _commitHistory(
        _snapshotWithRuntimeState(h.current),
        coalesceKey: 'resize_layer_$layerIndex',
        window: const Duration(milliseconds: 500),
      );
    });
  }

  void _onResizeCustomBoxDelta(String boxId, double sizeDelta) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      _customTextBoxes = _customTextBoxes
          .map(
            (CustomTextBox b) => b.id == boxId
                ? b.copyWith(fontSizeFrac: b.fontSizeFrac + sizeDelta)
                : b,
          )
          .toList(growable: false);
      _commitHistory(
        _snapshotWithRuntimeState(h.current),
        coalesceKey: 'resize_tb_$boxId',
        window: const Duration(milliseconds: 500),
      );
    });
  }

  void _onDragCustomBoxDelta(String boxId, double dxFrac, double dyFrac) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      _customTextBoxes = _customTextBoxes
          .map(
            (CustomTextBox b) =>
                b.id == boxId ? b.copyWith(x: b.x + dxFrac, y: b.y + dyFrac) : b,
          )
          .toList(growable: false);
      _commitHistory(
        _snapshotWithRuntimeState(h.current),
        coalesceKey: 'drag_tb_$boxId',
        window: const Duration(milliseconds: 500),
      );
    });
  }

  void _addCustomTextBox() {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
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
      _commitHistory(_snapshotWithRuntimeState(h.current));
    });
  }

  void _updateCustomTextBox(CustomTextBox updated, {String? coalesceKey}) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      _customTextBoxes = _customTextBoxes
          .map((CustomTextBox b) => b.id == updated.id ? updated : b)
          .toList(growable: false);
      _commitHistory(
        _snapshotWithRuntimeState(h.current),
        coalesceKey: coalesceKey,
      );
    });
  }

  void _deleteCustomTextBox(String boxId) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      _customTextBoxes = _customTextBoxes
          .where((CustomTextBox b) => b.id != boxId)
          .toList(growable: false);
      if (_selectedCustomBoxId == boxId) {
        _selectedCustomBoxId = null;
      }
      _commitHistory(_snapshotWithRuntimeState(h.current));
    });
  }

  CustomPhotoBox? _findCustomPhoto(String bind) {
    for (final CustomPhotoBox b in _customPhotoBoxes) {
      if (b.id == bind) {
        return b;
      }
    }
    return null;
  }

  Future<void> _addCustomPhotoBox() async {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    if (_customPhotoBoxes.length >= CustomPhotoBox.maxBoxes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum ${CustomPhotoBox.maxBoxes} extra photos per design.'),
        ),
      );
      return;
    }
    int seq = 1;
    while (_customPhotoBoxes.any((CustomPhotoBox b) => b.id == 'ep_$seq')) {
      seq++;
    }
    final String id = 'ep_$seq';
    final double offset = ((_customPhotoBoxes.length % 4) * 0.05);
    final CustomPhotoBox added = CustomPhotoBox(
      id: id,
      x: (0.50 + offset).clamp(0.18, 0.82),
      y: (0.50 + offset).clamp(0.18, 0.82),
      w: 0.28,
      h: 0.28,
      shape: ShapeKind.circle,
      borderWidthFrac: 0.025,
      borderColorHex: '#FFFFFF',
    );
    setState(() {
      _customPhotoBoxes = <CustomPhotoBox>[..._customPhotoBoxes, added];
      _selectedLayerIndex = null;
      _selectedCustomBoxId = null;
      _selectedOrderLinkType = null;
      _selectedCustomPhotoId = id;
      _activePhotoBind = id;
      _moveMode = true;
      _commitHistory(_snapshotWithRuntimeState(h.current));
    });
    await _pickPhoto(bind: id);
  }

  void _updateCustomPhotoBox(CustomPhotoBox updated, {String? coalesceKey}) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      _customPhotoBoxes = _customPhotoBoxes
          .map((CustomPhotoBox b) => b.id == updated.id ? updated : b)
          .toList(growable: false);
      _commitHistory(
        _snapshotWithRuntimeState(h.current),
        coalesceKey: coalesceKey,
        window: const Duration(milliseconds: 500),
      );
    });
  }

  void _onUpdateCustomPhotoRect(
    String photoId,
    double xFrac,
    double yFrac,
    double wFrac,
    double hFrac,
  ) {
    final CustomPhotoBox? existing = _findCustomPhoto(photoId);
    if (existing == null) {
      return;
    }
    _updateCustomPhotoBox(
      existing.copyWith(x: xFrac, y: yFrac, w: wFrac, h: hFrac),
      coalesceKey: 'ep_rect_$photoId',
    );
  }

  void _deleteCustomPhotoBox(String photoId) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    final Map<String, int> nextTokens =
        Map<String, int>.from(h.current.photoTokens)..remove(photoId);
    final Map<String, PhotoTransform> nextTransforms =
        Map<String, PhotoTransform>.from(h.current.photoTransforms)
          ..remove(photoId);
    setState(() {
      _customPhotoBoxes = _customPhotoBoxes
          .where((CustomPhotoBox b) => b.id != photoId)
          .toList(growable: false);
      if (_selectedCustomPhotoId == photoId) {
        _selectedCustomPhotoId = null;
      }
      if (_activePhotoBind == photoId) {
        _activePhotoBind = _imageSlotBinds.first;
      }
      _commitHistory(
        _snapshotWithRuntimeState(
          h.current.copyWith(
            photoTokens: Map<String, int>.unmodifiable(nextTokens),
            photoTransforms:
                Map<String, PhotoTransform>.unmodifiable(nextTransforms),
          ),
        ),
      );
    });
  }

  OrderLinkStyle _linkStyle = OrderLinkStyle.button;
  OrderLinkShape _linkShape = OrderLinkShape.pill;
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
      shape: _linkShape,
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
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      _linkRects = Map<OrderLinkType, (double, double, double, double)>.from(
        _linkRects,
      )..[type] = (xFrac, yFrac, wFrac, hFrac);
      _commitHistory(
        _snapshotWithRuntimeState(h.current),
        coalesceKey: 'link_rect_${type.name}',
        window: const Duration(milliseconds: 500),
      );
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
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (!_pickingPhoto && _hasUnsavedChanges) {
        _leftAppWithUnsaved = true;
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_leftAppWithUnsaved && mounted && _hasUnsavedChanges) {
        _leftAppWithUnsaved = false;
        Future<void>.microtask(_confirmLeaveEditor);
      } else {
        _leftAppWithUnsaved = false;
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _transformCtrl.dispose();
    for (final ui.Image img in _photoArchive.values) {
      img.dispose();
    }
    _photoArchive.clear();
    _photoBytesArchive.clear();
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

    PersistedEditorState restored = const PersistedEditorState();
    final Map<String, int> restoredPhotoTokens = <String, int>{};

    if (existing != null) {
      for (final MapEntry<String, String> e in existing.bindings.entries) {
        if (e.key == kEditorStateBindingKey) {
          restored = PersistedEditorState.decodeJson(e.value);
        } else {
          initialTexts[e.key] = e.value;
        }
      }
      for (final String bind in restored.photoBinds) {
        final Uint8List? bytes = await loadDesignPhoto(
          userId: userId,
          designId: existing.id,
          bind: bind,
        );
        if (bytes == null) {
          continue;
        }
        try {
          final ui.Codec codec =
              await ui.instantiateImageCodec(bytes, targetWidth: 1600);
          final ui.FrameInfo frame = await codec.getNextFrame();
          codec.dispose();
          if (!mounted) {
            frame.image.dispose();
            return;
          }
          final int token = _nextPhotoToken++;
          _photoArchive[token] = frame.image;
          _photoBytesArchive[token] = bytes;
          restoredPhotoTokens[bind] = token;
        } catch (_) {
          // Skip corrupted cached photo safely without blocking editor open.
        }
      }
    } else if (business != null) {
      putIfPresent('business.name', business.name);
      putIfPresent('business.tagline', business.tagline);
      putIfPresent('business.phone', business.phone);
      putIfPresent('business.address', business.address);
    }

    if (!mounted) {
      return;
    }

    final EditorSnapshot initialSnap = EditorSnapshot(
      title: existing?.title ?? (tpl?.title ?? 'My Design'),
      texts: Map<String, String>.unmodifiable(initialTexts),
      paletteIndex: restored.paletteIndex,
      textColorOverride: restored.textColorOverride,
      layerTextColors:
          Map<int, String>.unmodifiable(restored.layerTextColors),
      photoShapeOverride: restored.photoShapeOverride,
      photoBorderWidthOverride: restored.photoBorderWidthOverride,
      photoTransforms: Map<String, PhotoTransform>.unmodifiable(
        restored.photoTransforms,
      ),
      layerOffsets: Map<int, LayerOffset>.unmodifiable(restored.layerOffsets),
      customTextBoxes:
          List<CustomTextBox>.unmodifiable(restored.customTextBoxes),
      customPhotoBoxes:
          List<CustomPhotoBox>.unmodifiable(restored.customPhotoBoxes),
      photoTokens: Map<String, int>.unmodifiable(restoredPhotoTokens),
      showOrderButtons: restored.showOrderButtons,
      linkStyle: restored.linkStyle,
      linkShape: restored.linkShape,
      linkSize: restored.linkSize,
      linkColorMode: restored.linkColorMode,
      linkCustomColorHex: restored.linkCustomColorHex,
      websiteUrl: restored.websiteUrl,
      swiggyUrl: restored.swiggyUrl,
      zomatoUrl: restored.zomatoUrl,
      websiteLabel: restored.websiteLabel,
      swiggyLabel: restored.swiggyLabel,
      zomatoLabel: restored.zomatoLabel,
      linkRects:
          Map<OrderLinkType, (double, double, double, double)>.unmodifiable(
        restored.linkRects,
      ),
    );

    setState(() {
      _template = tpl;
      _designId = existing?.id;
      _revision = existing?.revision ?? 0;
      _restoreRuntimeFromSnapshot(initialSnap);
      _history = EditorHistory<EditorSnapshot>(initialSnap);
      _savedSnapshot = initialSnap;
      _textResetTick++;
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
      _commitHistory(
        _snapshotWithRuntimeState(
          h.current.copyWith(texts: Map<String, String>.unmodifiable(next)),
        ),
        coalesceKey: 'text_$key',
      );
    });
  }

  void _selectPalette(int index) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      _commitHistory(
        _snapshotWithRuntimeState(h.current.copyWith(paletteIndex: index)),
      );
    });
  }

  void _selectTextColor(String? hex, {int? targetLayerIndex}) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      if (targetLayerIndex != null) {
        final Map<int, String> next =
            Map<int, String>.from(h.current.layerTextColors);
        if (hex == null) {
          next.remove(targetLayerIndex);
        } else {
          next[targetLayerIndex] = hex;
        }
        _commitHistory(
          _snapshotWithRuntimeState(
            h.current.copyWith(
              layerTextColors: Map<int, String>.unmodifiable(next),
            ),
          ),
        );
      } else {
        // "All text" clears any per-layer overrides so the global choice applies cleanly.
        _commitHistory(
          _snapshotWithRuntimeState(
            hex == null
                ? h.current.copyWith(
                    clearTextColor: true,
                    layerTextColors: const <int, String>{},
                  )
                : h.current.copyWith(
                    textColorOverride: hex,
                    layerTextColors: const <int, String>{},
                  ),
          ),
        );
      }
    });
  }

  void _selectPhotoShape(ShapeKind? shape) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      _commitHistory(
        _snapshotWithRuntimeState(
          shape == null
              ? h.current.copyWith(clearPhotoShape: true)
              : h.current.copyWith(photoShapeOverride: shape),
        ),
      );
    });
  }

  void _selectPhotoBorder(double? widthFrac) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    setState(() {
      _commitHistory(
        _snapshotWithRuntimeState(
          widthFrac == null
              ? h.current.copyWith(clearPhotoBorder: true)
              : h.current.copyWith(photoBorderWidthOverride: widthFrac),
        ),
      );
    });
  }

  Future<void> _pickPhoto({String? bind}) async {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    final String targetBind = bind ?? _activePhotoBind;
    final XFile? file;
    _pickingPhoto = true;
    try {
      file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );
    } finally {
      _pickingPhoto = false;
    }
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
    final int token = _nextPhotoToken++;
    _photoArchive[token] = frame.image;
    _photoBytesArchive[token] = bytes;
    final Map<String, int> nextTokens = Map<String, int>.from(
      h.current.photoTokens,
    )..[targetBind] = token;
    final Map<String, PhotoTransform> nextTransforms =
        Map<String, PhotoTransform>.from(h.current.photoTransforms)
          ..[targetBind] = PhotoTransform.identity;
    setState(() {
      _activePhotoBind = targetBind;
      _commitHistory(
        _snapshotWithRuntimeState(
          h.current.copyWith(
            photoTokens: Map<String, int>.unmodifiable(nextTokens),
            photoTransforms:
                Map<String, PhotoTransform>.unmodifiable(nextTransforms),
          ),
        ),
      );
    });
  }

  void _updatePhotoTransform(String bind, PhotoTransform transform) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    final Map<String, PhotoTransform> next =
        Map<String, PhotoTransform>.from(h.current.photoTransforms)
          ..[bind] = transform.clamped();
    setState(() {
      _commitHistory(
        _snapshotWithRuntimeState(
          h.current.copyWith(
            photoTransforms: Map<String, PhotoTransform>.unmodifiable(next),
          ),
        ),
        coalesceKey: 'photo_xform_$bind',
        window: const Duration(milliseconds: 500),
      );
    });
  }

  void _removePhoto(String bind) {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    final Map<String, int> nextTokens = Map<String, int>.from(
      h.current.photoTokens,
    )..remove(bind);
    setState(() {
      _commitHistory(
        _snapshotWithRuntimeState(
          h.current.copyWith(
            photoTokens: Map<String, int>.unmodifiable(nextTokens),
          ),
        ),
      );
    });
  }

  bool get _hasUnsavedChanges {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null || _savedSnapshot == null) {
      return false;
    }
    return h.current != _savedSnapshot;
  }

  Future<void> _confirmLeaveEditor() async {
    if (_leaveDialogOpen) {
      return;
    }
    if (!_hasUnsavedChanges) {
      setState(() => _allowPop = true);
      if (mounted) {
        Navigator.of(context).pop();
      }
      return;
    }
    _leaveDialogOpen = true;
    final String? choice;
    try {
      choice = await showDialog<String>(
        context: context,
        barrierDismissible: true,
        builder: (BuildContext ctx) => AlertDialog(
          title: const Text('Unsaved changes'),
          content: const Text(
            'Do you want to save your design before leaving?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('continue'),
              child: const Text('Continue'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('discard'),
              child: const Text(
                'Discard',
                style: TextStyle(color: AppTheme.danger),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop('save'),
              child: const Text('Save'),
            ),
          ],
        ),
      );
    } finally {
      _leaveDialogOpen = false;
    }
    if (!mounted) {
      return;
    }
    if (choice == 'save') {
      final bool savedOk = await _save();
      if (savedOk && mounted) {
        setState(() => _allowPop = true);
        Navigator.of(context).pop();
      }
    } else if (choice == 'discard') {
      setState(() => _allowPop = true);
      Navigator.of(context).pop();
    }
    // Null (outside tap / system back) or 'continue' cancels leaving.
  }

  Future<bool> _save() async {
    final TemplateCatalogItem? tpl = _template;
    final EditorHistory<EditorSnapshot>? h = _history;
    if (tpl == null || h == null || _saving) {
      return false;
    }
    final AppStrings strings = ref.read(appStringsProvider);
    final String userId = ref.read(activeUserIdProvider);

    final ConsentRecord? consent =
        await ref.read(consentRepositoryProvider).getLatest(userId);
    if (consent == null || !consent.isActive) {
      if (!mounted) {
        return false;
      }
      final bool accepted = await showDpdpConsentSheet(context);
      if (!accepted) {
        return false;
      }
    }

    setState(() => _saving = true);
    try {
      final String id =
          _designId ?? 'd_${DateTime.now().toUtc().microsecondsSinceEpoch}';
      final EditorSnapshot snap = _snapshotWithRuntimeState(h.current);

      final List<String> savedPhotoBinds = <String>[];
      for (final MapEntry<String, int> entry in snap.photoTokens.entries) {
        final Uint8List? bytes = _photoBytesArchive[entry.value];
        if (bytes != null) {
          await saveDesignPhoto(
            userId: userId,
            designId: id,
            bind: entry.key,
            bytes: bytes,
          );
          savedPhotoBinds.add(entry.key);
        }
      }

      final PersistedEditorState fullState = PersistedEditorState(
        paletteIndex: snap.paletteIndex,
        textColorOverride: snap.textColorOverride,
        layerTextColors: snap.layerTextColors,
        photoShapeOverride: snap.photoShapeOverride,
        photoBorderWidthOverride: snap.photoBorderWidthOverride,
        photoTransforms: snap.photoTransforms,
        photoBinds: savedPhotoBinds,
        layerOffsets: snap.layerOffsets,
        customTextBoxes: snap.customTextBoxes,
        customPhotoBoxes: snap.customPhotoBoxes,
        showOrderButtons: snap.showOrderButtons,
        linkStyle: snap.linkStyle,
        linkShape: snap.linkShape,
        linkSize: snap.linkSize,
        linkColorMode: snap.linkColorMode,
        linkCustomColorHex: snap.linkCustomColorHex,
        websiteUrl: snap.websiteUrl,
        swiggyUrl: snap.swiggyUrl,
        zomatoUrl: snap.zomatoUrl,
        websiteLabel: snap.websiteLabel,
        swiggyLabel: snap.swiggyLabel,
        zomatoLabel: snap.zomatoLabel,
        linkRects: snap.linkRects,
      );

      final Map<String, String> combinedBindings = <String, String>{
        ...snap.texts,
        kEditorStateBindingKey: fullState.encodeJson(),
      };

      final SavedDesign saved =
          await ref.read(designRepositoryProvider).saveDesign(
                SavedDesign(
                  id: id,
                  userId: userId,
                  title: snap.title,
                  templateId: tpl.id,
                  templateVersion: tpl.version,
                  revision: _revision,
                  bindings: combinedBindings,
                  updatedAt: DateTime.now().toUtc(),
                ),
              );
      _designId = saved.id;
      _revision = saved.revision;
      _savedSnapshot = snap;
      ref.invalidate(myDesignsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.savedMessage)),
        );
      }
      return true;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  TemplateBindings _currentBindings(EditorSnapshot snap) {
    final Map<String, String> imageIds = <String, String>{};
    for (final MapEntry<String, int> e in snap.photoTokens.entries) {
      if (_photoArchive.containsKey(e.value)) {
        imageIds[e.key] = 'local_photo_${e.value}';
      }
    }
    return TemplateBindings(
      texts: snap.texts,
      imageAssetIds: imageIds,
    );
  }

  // First red visiting card and first story card export cleanly without watermark.
  static const Set<String> _watermarkExemptTemplates = <String>{
    'tpl_visiting_card_burger',
    'tpl_social_story_amber_spotlight',
  };

  bool _shouldApplyWatermark(TemplateCatalogItem tpl, bool isPro) {
    if (isPro) {
      return false;
    }
    return !_watermarkExemptTemplates.contains(tpl.id);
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
        layerTextColors: h.current.layerTextColors,
        photoShapeOverride: h.current.photoShapeOverride,
        photoBorderWidthOverride: h.current.photoBorderWidthOverride,
        photoTransforms: h.current.photoTransforms,
        layerOffsets: _layerOffsets,
        customPhotoBoxes: _customPhotoBoxes,
        customTextBoxes: _customTextBoxes,
        orderLinkBar: _validatedOrderLinkBar,
        photoImages: _activePhotoMap(h.current),
        applyWatermark: _shouldApplyWatermark(tpl, isPro),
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
        layerTextColors: h.current.layerTextColors,
        photoShapeOverride: h.current.photoShapeOverride,
        photoBorderWidthOverride: h.current.photoBorderWidthOverride,
        photoTransforms: h.current.photoTransforms,
        layerOffsets: _layerOffsets,
        customPhotoBoxes: _customPhotoBoxes,
        customTextBoxes: _customTextBoxes,
        orderLinkBar: _validatedOrderLinkBar,
        photoImages: _activePhotoMap(h.current),
        applyWatermark: _shouldApplyWatermark(tpl, isPro),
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
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        contentPadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.md,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppTheme.successSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.download_done_rounded,
                color: AppTheme.success,
                size: 30,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Downloaded!',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              result.fileName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              result.savedToDownloads
                  ? 'Saved in ${result.downloadLocation ?? 'Downloads'} • ${result.pixelWidth}×${result.pixelHeight} px'
                  : 'Ready to save or share • ${result.pixelWidth}×${result.pixelHeight} px',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.inkMuted,
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        actions: <Widget>[
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              _exportService.shareExport(result);
            },
            icon: const Icon(Icons.ios_share, size: 17),
            label: const Text('Share'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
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
        layerTextColors: h.current.layerTextColors,
        photoShapeOverride: h.current.photoShapeOverride,
        photoBorderWidthOverride: h.current.photoBorderWidthOverride,
        photoTransforms: h.current.photoTransforms,
        layerOffsets: _layerOffsets,
        customPhotoBoxes: _customPhotoBoxes,
        customTextBoxes: _customTextBoxes,
        orderLinkBar: _validatedOrderLinkBar,
        photoImages: _activePhotoMap(h.current),
        applyWatermark: _shouldApplyWatermark(tpl, isPro),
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

  Future<void> _renameDesign() async {
    final EditorHistory<EditorSnapshot>? h = _history;
    if (h == null) {
      return;
    }
    final TextEditingController controller =
        TextEditingController(text: h.current.title);
    String? nextTitle;
    try {
      nextTitle = await showDialog<String>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: const Text('Rename design'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 80,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Design name',
              hintText: 'e.g. Shop A, Shop B',
            ),
            onSubmitted: (String value) => Navigator.of(ctx).pop(value),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text),
              child: const Text('Save'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
    if (nextTitle == null || !mounted) {
      return;
    }
    final String cleanTitle = TemplateValidator.sanitizeText(nextTitle).trim();
    if (cleanTitle.isEmpty || cleanTitle == h.current.title) {
      return;
    }
    setState(() {
      _commitHistory(
        _snapshotWithRuntimeState(h.current.copyWith(title: cleanTitle)),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      Future<void>.microtask(_hydrate);
    }
    final TemplateCatalogItem? tpl = _template;
    final EditorHistory<EditorSnapshot>? h = _history;
    final AppStrings strings = ref.watch(appStringsProvider);

    return PopScope(
      canPop: _allowPop || !_hasUnsavedChanges,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          _confirmLeaveEditor();
        }
      },
      child: Scaffold(
      appBar: AppBar(
        title: h == null
            ? Text(strings.navTemplates)
            : InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _renameDesign,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          h.current.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: AppTheme.inkMuted,
                      ),
                    ],
                  ),
                ),
              ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Undo',
            onPressed: (h?.canUndo ?? false) ? _undo : null,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Redo',
            onPressed: (h?.canRedo ?? false) ? _redo : null,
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
                          child: Listener(
                            onPointerDown: (PointerDownEvent event) {
                              final bool wasMulti = _activePointers.length >= 2;
                              _activePointers.add(event.pointer);
                              _pointerPositions[event.pointer] = event.position;
                              if (_activePointers.length == 2) {
                                final List<Offset> pts = _pointerPositions.values
                                    .take(2)
                                    .toList(growable: false);
                                _lastPinchDist = (pts[0] - pts[1]).distance;
                              } else {
                                _lastPinchDist = null;
                              }
                              final bool isMulti = _activePointers.length >= 2;
                              if (isMulti != wasMulti) {
                                setState(() {});
                              }
                            },
                            onPointerMove: (PointerMoveEvent event) {
                              if (!_pointerPositions.containsKey(event.pointer)) {
                                return;
                              }
                              _pointerPositions[event.pointer] = event.position;
                              if (_activePointers.length == 2 &&
                                  _hasSelectedScalableItem) {
                                final List<Offset> pts = _pointerPositions.values
                                    .take(2)
                                    .toList(growable: false);
                                final double dist = (pts[0] - pts[1]).distance;
                                final double? prev = _lastPinchDist;
                                if (prev != null && prev > 12 && dist > 12) {
                                  _scaleSelectedItem(dist / prev);
                                }
                                _lastPinchDist = dist;
                              }
                            },
                            onPointerUp: (PointerUpEvent event) {
                              final bool wasMulti = _activePointers.length >= 2;
                              _activePointers.remove(event.pointer);
                              _pointerPositions.remove(event.pointer);
                              _lastPinchDist = null;
                              final bool isMulti = _activePointers.length >= 2;
                              if (isMulti != wasMulti) {
                                setState(() {});
                              }
                            },
                            onPointerCancel: (PointerCancelEvent event) {
                              final bool wasMulti = _activePointers.length >= 2;
                              _activePointers.remove(event.pointer);
                              _pointerPositions.remove(event.pointer);
                              _lastPinchDist = null;
                              final bool isMulti = _activePointers.length >= 2;
                              if (isMulti != wasMulti) {
                                setState(() {});
                              }
                            },
                            child: InteractiveViewer(
                              transformationController: _transformCtrl,
                              panEnabled: !_moveMode ||
                                  (_activePointers.length >= 2 &&
                                      !_hasSelectedScalableItem),
                              scaleEnabled: !_hasSelectedScalableItem,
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
                                    layerTextColors: h.current.layerTextColors,
                                    photoShapeOverride:
                                        h.current.photoShapeOverride,
                                    photoBorderWidthOverride:
                                        h.current.photoBorderWidthOverride,
                                    photoTransforms: h.current.photoTransforms,
                                    layerOffsets: _layerOffsets,
                                    customPhotoBoxes: _customPhotoBoxes,
                                    customTextBoxes: _customTextBoxes,
                                    photoImages: _activePhotoMap(h.current),
                                    onTapImageSlot: (String bind) {
                                      final bool hasSlotPhoto =
                                          h.current.photoTokens.containsKey(bind);
                                      setState(() {
                                        _activePhotoBind = bind;
                                        _selectedCustomPhotoId =
                                            _findCustomPhoto(bind)?.id;
                                        _activeTool =
                                            2; // Open Photo tab for this slot
                                      });
                                      if (!hasSlotPhoto) {
                                        _pickPhoto(bind: bind);
                                      }
                                    },
                                    orderLinkBar: _validatedOrderLinkBar,
                                    selectedOrderLinkType:
                                        _selectedOrderLinkType,
                                    onTapOrderLink: _handleTapOrderLink,
                                    onSelectOrderLink: (OrderLinkType? t) =>
                                        setState(
                                            () => _selectedOrderLinkType = t),
                                    onUpdateOrderLinkRect:
                                        _onUpdateOrderLinkRect,
                                    interactiveMove: _moveMode,
                                    suspendItemGestures:
                                        _activePointers.length >= 2,
                                    selectedLayerIndex: _selectedLayerIndex,
                                    selectedCustomBoxId: _selectedCustomBoxId,
                                    selectedCustomPhotoId:
                                        _selectedCustomPhotoId,
                                    onSelectLayer: (int? idx) => setState(() {
                                      _selectedLayerIndex = idx;
                                      if (idx != null) {
                                        _selectedOrderLinkType = null;
                                        _selectedCustomPhotoId = null;
                                      }
                                    }),
                                    onSelectCustomBox: (String? id) =>
                                        setState(() {
                                      _selectedCustomBoxId = id;
                                      if (id != null) {
                                        _selectedOrderLinkType = null;
                                        _selectedCustomPhotoId = null;
                                      }
                                    }),
                                    onSelectCustomPhoto: (String? id) =>
                                        setState(() {
                                      _selectedCustomPhotoId = id;
                                      if (id != null) {
                                        _activePhotoBind = id;
                                        _selectedLayerIndex = null;
                                        _selectedCustomBoxId = null;
                                        _selectedOrderLinkType = null;
                                        _activeTool = 2;
                                      }
                                    }),
                                    onDragLayerDelta: _onDragLayerDelta,
                                    onResizeLayerDelta: _onResizeLayerDelta,
                                    onDragCustomBoxDelta: _onDragCustomBoxDelta,
                                    onResizeCustomBoxDelta:
                                        _onResizeCustomBoxDelta,
                                    onUpdateCustomPhotoRect:
                                        _onUpdateCustomPhotoRect,
                                    dpi: 120,
                                  ),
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
                                    onTap: () => setState(() {
                                      _moveMode = !_moveMode;
                                      if (!_moveMode) {
                                        _selectedLayerIndex = null;
                                        _selectedCustomBoxId = null;
                                        _selectedCustomPhotoId = null;
                                        _selectedOrderLinkType = null;
                                        _lastPinchDist = null;
                                      }
                                    }),
                                  ),
                                  if (_hasSelectedScalableItem) ...<Widget>[
                                    const SizedBox(width: 4),
                                    _StageToolChip(
                                      icon: Icons.check_rounded,
                                      label: 'Done',
                                      active: false,
                                      onTap: _clearSelection,
                                    ),
                                  ],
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
                                        _commitHistory(
                                          _snapshotWithRuntimeState(h.current),
                                        );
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
                            child: _EditorToolBar(
                              activeIndex: _activeTool,
                              onSelect: (int idx) =>
                                  setState(() => _activeTool = idx),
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
                                  onUpdateCustomBox: (CustomTextBox updated) =>
                                      _updateCustomTextBox(
                                    updated,
                                    coalesceKey: 'edit_tb_${updated.id}',
                                  ),
                                  onDeleteCustomBox: _deleteCustomTextBox,
                                ),
                              1 => _ColorsToolPanel(
                                  schema: tpl.schema,
                                  texts: h.current.texts,
                                  presets: _palettePresets,
                                  selectedIndex: h.current.paletteIndex,
                                  selectedLayerIndex: _selectedLayerIndex,
                                  selectedTextColor: h.current.textColorOverride,
                                  layerTextColors: h.current.layerTextColors,
                                  onSelect: _selectPalette,
                                  onSelectLayer: (int? idx) => setState(() {
                                    _selectedLayerIndex = idx;
                                    if (idx != null) {
                                      _selectedOrderLinkType = null;
                                      _selectedCustomBoxId = null;
                                    }
                                  }),
                                  onSelectTextColor: (String? hex, {int? layerIndex}) =>
                                      _selectTextColor(
                                    hex,
                                    targetLayerIndex: layerIndex,
                                  ),
                                ),
                              2 => _PhotoToolPanel(
                                  slotBinds: _imageSlotBinds,
                                  customPhotoBoxes: _customPhotoBoxes,
                                  activeBind: _activePhotoBind,
                                  populatedBinds: h.current.photoTokens.keys.toSet(),
                                  activeTransform:
                                      h.current.photoTransforms[_activePhotoBind] ??
                                          PhotoTransform.identity,
                                  selectedShape: _findCustomPhoto(_activePhotoBind)?.shape ??
                                      h.current.photoShapeOverride,
                                  selectedBorder: _findCustomPhoto(_activePhotoBind)?.borderWidthFrac ??
                                      h.current.photoBorderWidthOverride,
                                  isExtraPhotoActive:
                                      _findCustomPhoto(_activePhotoBind) != null,
                                  onSelectSlot: (String bind) => setState(() {
                                    _activePhotoBind = bind;
                                    _selectedCustomPhotoId =
                                        _findCustomPhoto(bind)?.id;
                                  }),
                                  onAddExtraPhoto: _addCustomPhotoBox,
                                  onDeleteExtraPhoto: () =>
                                      _deleteCustomPhotoBox(_activePhotoBind),
                                  onPick: () => _pickPhoto(bind: _activePhotoBind),
                                  onRemove: () => _removePhoto(_activePhotoBind),
                                  onTransformChanged: (PhotoTransform xform) =>
                                      _updatePhotoTransform(
                                    _activePhotoBind,
                                    xform,
                                  ),
                                  onSelectShape: (ShapeKind? shape) {
                                    final CustomPhotoBox? extra =
                                        _findCustomPhoto(_activePhotoBind);
                                    if (extra != null) {
                                      _updateCustomPhotoBox(
                                        extra.copyWith(
                                          shape: shape ?? ShapeKind.circle,
                                        ),
                                      );
                                    } else {
                                      _selectPhotoShape(shape);
                                    }
                                  },
                                  onSelectBorder: (double? widthFrac) {
                                    final CustomPhotoBox? extra =
                                        _findCustomPhoto(_activePhotoBind);
                                    if (extra != null) {
                                      _updateCustomPhotoBox(
                                        extra.copyWith(
                                          borderWidthFrac: widthFrac ?? 0.025,
                                        ),
                                      );
                                    } else {
                                      _selectPhotoBorder(widthFrac);
                                    }
                                  },
                                ),
                              _ => _LinksToolPanel(
                                  resetTick: _textResetTick,
                                  enabled: _showOrderButtons,
                                  style: _linkStyle,
                                  shape: _linkShape,
                                  size: _linkSize,
                                  colorMode: _linkColorMode,
                                  customColorHex: _linkCustomColorHex,
                                  websiteUrl: _websiteUrl,
                                  swiggyUrl: _swiggyUrl,
                                  zomatoUrl: _zomatoUrl,
                                  websiteLabel: _websiteLabel,
                                  swiggyLabel: _swiggyLabel,
                                  zomatoLabel: _zomatoLabel,
                                  onToggle: (bool v) => setState(() {
                                    _showOrderButtons = v;
                                    _commitHistory(
                                      _snapshotWithRuntimeState(h.current),
                                    );
                                  }),
                                  onStyleChanged: (OrderLinkStyle s) =>
                                      setState(() {
                                    _linkStyle = s;
                                    _commitHistory(
                                      _snapshotWithRuntimeState(h.current),
                                    );
                                  }),
                                  onShapeChanged: (OrderLinkShape sh) =>
                                      setState(() {
                                    _linkShape = sh;
                                    _commitHistory(
                                      _snapshotWithRuntimeState(h.current),
                                    );
                                  }),
                                  onSizeChanged: (OrderLinkSize sz) =>
                                      setState(() {
                                    _linkSize = sz;
                                    _commitHistory(
                                      _snapshotWithRuntimeState(h.current),
                                    );
                                  }),
                                  onColorModeChanged: (OrderLinkColorMode m) =>
                                      setState(() {
                                    _linkColorMode = m;
                                    _commitHistory(
                                      _snapshotWithRuntimeState(h.current),
                                    );
                                  }),
                                  onCustomColorChanged: (String hex) =>
                                      setState(() {
                                    _linkColorMode = OrderLinkColorMode.custom;
                                    _linkCustomColorHex = hex;
                                    _commitHistory(
                                      _snapshotWithRuntimeState(h.current),
                                    );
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
                                      _commitHistory(
                                        _snapshotWithRuntimeState(h.current),
                                        coalesceKey: 'link_url_${t.name}',
                                      );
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
                                      _commitHistory(
                                        _snapshotWithRuntimeState(h.current),
                                        coalesceKey: 'link_label_${t.name}',
                                      );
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
                resetTick: resetTick,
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
                minLines: multiline ? 4 : 1,
                maxLines: multiline ? 10 : 1,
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

class _EditorToolBar extends StatelessWidget {
  const _EditorToolBar({
    required this.activeIndex,
    required this.onSelect,
  });

  final int activeIndex;
  final ValueChanged<int> onSelect;

  static const List<(int, IconData, String)> _items =
      <(int, IconData, String)>[
    (0, Icons.text_fields, 'Text'),
    (1, Icons.palette_outlined, 'Color'),
    (2, Icons.photo_outlined, 'Photo'),
    (3, Icons.link, 'Links'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadii.control + 2),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        children: _items.map(((int, IconData, String) item) {
          final bool active = item.$1 == activeIndex;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.control),
              onTap: () => onSelect(item.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: active ? AppTheme.brandBlueSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  border: active
                      ? Border.all(color: AppTheme.brandBlueBorder)
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      item.$2,
                      size: 18,
                      color: active ? AppTheme.brandBlue : AppTheme.inkMuted,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.$3,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                        color: active
                            ? AppTheme.brandBlueDeep
                            : AppTheme.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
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
    required this.resetTick,
    required this.onChanged,
    required this.onDelete,
  });

  final CustomTextBox box;
  final int resetTick;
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
                  key: ValueKey<String>('${box.id}-$resetTick'),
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
    required this.schema,
    required this.texts,
    required this.presets,
    required this.selectedIndex,
    required this.selectedLayerIndex,
    required this.selectedTextColor,
    required this.layerTextColors,
    required this.onSelect,
    required this.onSelectLayer,
    required this.onSelectTextColor,
  });

  final TemplateSchema schema;
  final Map<String, String> texts;
  final List<ColorPalette> presets;
  final int selectedIndex;
  final int? selectedLayerIndex;
  final String? selectedTextColor;
  final Map<int, String> layerTextColors;
  final void Function(int index) onSelect;
  final void Function(int? layerIndex) onSelectLayer;
  final void Function(String? hex, {int? layerIndex}) onSelectTextColor;

  static String _shortLayerLabel(int index, TextLayer layer, Map<String, String> texts) {
    final String raw = (texts[layer.bind] ?? layer.fallbackText)
        .replaceAll('\n', ' ')
        .trim();
    if (raw.isEmpty) {
      return layer.bind.split('.').last;
    }
    return raw.length > 18 ? '${raw.substring(0, 18)}…' : raw;
  }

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
        Builder(
          builder: (BuildContext context) {
            final List<(int, TextLayer)> textLayers = <(int, TextLayer)>[
              for (int i = 0; i < schema.layers.length; i++)
                if (schema.layers[i] is TextLayer)
                  (i, schema.layers[i] as TextLayer),
            ];
            final bool targetingSingle = selectedLayerIndex != null &&
                textLayers.any(((int, TextLayer) e) => e.$1 == selectedLayerIndex);
            final int? activeLayerIdx =
                targetingSingle ? selectedLayerIndex : null;
            final String? activeHex = activeLayerIdx != null
                ? layerTextColors[activeLayerIdx]
                : selectedTextColor;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      'Text Color',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.brandBlueSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        activeLayerIdx != null
                            ? 'Selected text only'
                            : 'All text',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.brandBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: <Widget>[
                      ChoiceChip(
                        label: const Text(
                          'All text',
                          style: TextStyle(fontSize: 11),
                        ),
                        selected: activeLayerIdx == null,
                        onSelected: (_) => onSelectLayer(null),
                      ),
                      for (final (int idx, TextLayer layer) in textLayers) ...<Widget>[
                        const SizedBox(width: 6),
                        ChoiceChip(
                          label: Text(
                            _shortLayerLabel(idx, layer, texts),
                            style: const TextStyle(fontSize: 11),
                          ),
                          selected: activeLayerIdx == idx,
                          onSelected: (_) => onSelectLayer(idx),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  height: 58,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _textSwatches.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: AppSpacing.sm),
                    itemBuilder: (BuildContext context, int index) {
                      final (String? hex, String label, int colorValue) =
                          _textSwatches[index];
                      final bool active = hex == activeHex;
                      return InkWell(
                        borderRadius: BorderRadius.circular(AppRadii.control),
                        onTap: () => onSelectTextColor(
                          hex,
                          layerIndex: activeLayerIdx,
                        ),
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
                                      ? AppTheme.brandBlue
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
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: active
                                    ? AppTheme.brandBlueDeep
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
          },
        ),
      ],
    );
  }
}

class _PhotoToolPanel extends StatelessWidget {
  const _PhotoToolPanel({
    required this.slotBinds,
    required this.customPhotoBoxes,
    required this.activeBind,
    required this.populatedBinds,
    required this.activeTransform,
    required this.selectedShape,
    required this.selectedBorder,
    required this.isExtraPhotoActive,
    required this.onSelectSlot,
    required this.onAddExtraPhoto,
    required this.onDeleteExtraPhoto,
    required this.onPick,
    required this.onRemove,
    required this.onTransformChanged,
    required this.onSelectShape,
    required this.onSelectBorder,
  });

  final List<String> slotBinds;
  final List<CustomPhotoBox> customPhotoBoxes;
  final String activeBind;
  final Set<String> populatedBinds;
  final PhotoTransform activeTransform;
  final ShapeKind? selectedShape;
  final double? selectedBorder;
  final bool isExtraPhotoActive;
  final void Function(String bind) onSelectSlot;
  final VoidCallback onAddExtraPhoto;
  final VoidCallback onDeleteExtraPhoto;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final void Function(PhotoTransform transform) onTransformChanged;
  final void Function(ShapeKind? shape) onSelectShape;
  final void Function(double? widthFrac) onSelectBorder;

  String _slotLabel(String bind) {
    final int extraIdx =
        customPhotoBoxes.indexWhere((CustomPhotoBox b) => b.id == bind);
    if (extraIdx >= 0) {
      return 'Extra ${extraIdx + 1}';
    }
    return switch (bind) {
      'photo' => 'Photo 1',
      'secondaryPhoto' => 'Photo 2',
      'business.logo' => 'Logo',
      _ => bind,
    };
  }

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
    final bool hasActivePhoto = populatedBinds.contains(activeBind);
    final List<String> allBinds = <String>[
      ...slotBinds,
      ...customPhotoBoxes.map((CustomPhotoBox b) => b.id),
    ];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        OutlinedButton.icon(
          onPressed: customPhotoBoxes.length >= CustomPhotoBox.maxBoxes
              ? null
              : onAddExtraPhoto,
          icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
          label: Text(
            'Add extra photo (${customPhotoBoxes.length}/${CustomPhotoBox.maxBoxes})',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (allBinds.length > 1) ...<Widget>[
          Text(
            'Select Photo Frame (or tap directly on card)',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: allBinds.map((String bind) {
              final bool selected = bind == activeBind;
              final bool filled = populatedBinds.contains(bind);
              return ChoiceChip(
                avatar: Icon(
                  filled ? Icons.check_circle : Icons.add_photo_alternate_outlined,
                  size: 16,
                  color: selected
                      ? Colors.white
                      : (filled ? AppTheme.success : AppTheme.inkSubtle),
                ),
                label: Text(_slotLabel(bind)),
                selected: selected,
                onSelected: (_) => onSelectSlot(bind),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Row(
          children: <Widget>[
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: Text(
                  hasActivePhoto
                      ? 'Replace ${_slotLabel(activeBind)}'
                      : 'Add ${_slotLabel(activeBind)}',
                ),
              ),
            ),
            if (hasActivePhoto) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Remove'),
              ),
            ],
            if (isExtraPhotoActive) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                tooltip: 'Delete extra photo frame',
                onPressed: onDeleteExtraPhoto,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppTheme.danger,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (hasActivePhoto) ...<Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      'Adjust ${_slotLabel(activeBind)} Inside Shape',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (!activeTransform.isIdentity)
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () =>
                            onTransformChanged(PhotoTransform.identity),
                        child: const Text(
                          'Reset',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                  ],
                ),
                _PhotoSliderRow(
                  icon: Icons.zoom_in,
                  label: 'Zoom',
                  valueText: '${activeTransform.zoom.toStringAsFixed(1)}×',
                  value: activeTransform.zoom,
                  min: 1.0,
                  max: 3.5,
                  onChanged: (double v) =>
                      onTransformChanged(activeTransform.copyWith(zoom: v)),
                ),
                _PhotoSliderRow(
                  icon: Icons.rotate_right,
                  label: 'Tilt',
                  valueText: '${activeTransform.rotationDeg.round()}°',
                  value: activeTransform.rotationDeg,
                  min: -45.0,
                  max: 45.0,
                  onChanged: (double v) => onTransformChanged(
                    activeTransform.copyWith(rotationDeg: v),
                  ),
                ),
                _PhotoSliderRow(
                  icon: Icons.swap_horiz,
                  label: 'Move X',
                  valueText: '${(activeTransform.offsetX * 100).round()}%',
                  value: activeTransform.offsetX,
                  min: -0.8,
                  max: 0.8,
                  onChanged: (double v) =>
                      onTransformChanged(activeTransform.copyWith(offsetX: v)),
                ),
                _PhotoSliderRow(
                  icon: Icons.swap_vert,
                  label: 'Move Y',
                  valueText: '${(activeTransform.offsetY * 100).round()}%',
                  value: activeTransform.offsetY,
                  min: -0.8,
                  max: 0.8,
                  onChanged: (double v) =>
                      onTransformChanged(activeTransform.copyWith(offsetY: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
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

class _PhotoSliderRow extends StatelessWidget {
  const _PhotoSliderRow({
    required this.icon,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: Row(
        children: <Widget>[
          Icon(icon, size: 15, color: AppTheme.inkMuted),
          const SizedBox(width: 6),
          SizedBox(
            width: 48,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkSecondary,
              ),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2.5,
                thumbShape:
                    const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape:
                    const RoundSliderOverlayShape(overlayRadius: 12),
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              valueText,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportBottomSheet extends StatefulWidget {
  const _ExportBottomSheet({
    required this.schema,
    required this.bindings,
    required this.paletteOverride,
    required this.textColorOverride,
    required this.layerTextColors,
    required this.photoShapeOverride,
    required this.photoBorderWidthOverride,
    required this.photoTransforms,
    required this.layerOffsets,
    required this.customPhotoBoxes,
    required this.customTextBoxes,
    required this.orderLinkBar,
    required this.photoImages,
    required this.applyWatermark,
    required this.onExportPrint,
    required this.onExportMockup,
  });

  final TemplateSchema schema;
  final TemplateBindings bindings;
  final ColorPalette? paletteOverride;
  final String? textColorOverride;
  final Map<int, String> layerTextColors;
  final ShapeKind? photoShapeOverride;
  final double? photoBorderWidthOverride;
  final Map<String, PhotoTransform> photoTransforms;
  final Map<int, LayerOffset> layerOffsets;
  final List<CustomPhotoBox> customPhotoBoxes;
  final List<CustomTextBox> customTextBoxes;
  final OrderLinkBarConfig orderLinkBar;
  final Map<String, ui.Image> photoImages;
  final bool applyWatermark;
  final void Function(ExportFormat format) onExportPrint;
  final void Function(MockupLayout layout, MockupBackdrop backdrop)
      onExportMockup;

  @override
  State<_ExportBottomSheet> createState() => _ExportBottomSheetState();
}

class _ExportBottomSheetState extends State<_ExportBottomSheet> {
  late int _mode; // 0 = Print 300 DPI / Clickable PDF, 1 = Mockup Flat-Lay
  MockupLayout _layout = MockupLayout.stackedPair;
  MockupBackdrop _backdrop = MockupBackdrop.studioPaper;
  ui.Image? _watermarkIcon;

  @override
  void initState() {
    super.initState();
    // Default to Print/PDF whenever order links are present so users immediately
    // see the clickable PDF export (PNG/Mockup images are static).
    _mode = widget.orderLinkBar.isNotEmpty ? 0 : 1;
    if (widget.applyWatermark) {
      _loadPreviewWatermark();
    }
  }

  Future<void> _loadPreviewWatermark() async {
    try {
      final ByteData raw =
          await rootBundle.load(ExportService.watermarkAssetPath);
      final ui.Codec codec =
          await ui.instantiateImageCodec(raw.buffer.asUint8List());
      final ui.FrameInfo frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _watermarkIcon = frame.image);
    } catch (_) {
      // Non-fatal in preview; export pipeline loads independently.
    }
  }

  @override
  void dispose() {
    _watermarkIcon?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final RenderScene backScene = SceneBuilder.build(
      schema: widget.schema,
      bindings: widget.bindings,
      measurer: const FlutterTextMeasurer(),
      paletteOverride: widget.paletteOverride,
      textColorOverride: widget.textColorOverride,
      layerTextColors: widget.layerTextColors,
      photoShapeOverride: widget.photoShapeOverride,
      photoBorderWidthOverride: widget.photoBorderWidthOverride,
      photoTransforms: widget.photoTransforms,
      layerOffsets: widget.layerOffsets,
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
                  icon: Icon(Icons.crop_free_rounded, size: 18),
                  label: Text(
                    'Full / PDF',
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
                ButtonSegment<int>(
                  value: 1,
                  icon: Icon(Icons.layers_outlined, size: 18),
                  label: Text(
                    'Mockup',
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ],
              selected: <int>{_mode},
              onSelectionChanged: (Set<int> s) {
                setState(() => _mode = s.first);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_mode == 0) ...<Widget>[
              if (widget.orderLinkBar.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm + 2),
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppTheme.brandBlueSoft,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(color: AppTheme.brandBlueBorder),
                  ),
                  child: const Row(
                    children: <Widget>[
                      Icon(
                        Icons.link_rounded,
                        size: 17,
                        color: AppTheme.brandBlue,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Export as PDF to keep Swiggy / Zomato / Website buttons clickable. PNG images are static.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.brandBlueDeep,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Text(
                  'Exact trim + bleed dimensions for WhatsApp or print shops.',
                  style: theme.textTheme.bodySmall,
                ),
              const SizedBox(height: AppSpacing.xs),
              if (widget.orderLinkBar.isNotEmpty) ...<Widget>[
                ElevatedButton.icon(
                  onPressed: () => widget.onExportPrint(ExportFormat.pdf),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Export Clickable PDF (Links Work)'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () => widget.onExportPrint(ExportFormat.fullScreen),
                  icon: const Icon(Icons.fullscreen_rounded),
                  label: const Text('Full Screen PNG (No Background)'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () => widget.onExportPrint(ExportFormat.png),
                  icon: const Icon(Icons.print_outlined),
                  label: const Text('Print 300 DPI PNG (With Bleed)'),
                ),
              ] else ...<Widget>[
                ElevatedButton.icon(
                  onPressed: () => widget.onExportPrint(ExportFormat.fullScreen),
                  icon: const Icon(Icons.fullscreen_rounded),
                  label: const Text('Full Screen PNG (No Background)'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () => widget.onExportPrint(ExportFormat.png),
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Export 300 DPI PNG (With Bleed)'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () => widget.onExportPrint(ExportFormat.pdf),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Export Print PDF (300 DPI raster)'),
                ),
              ],
            ] else ...<Widget>[
              if (widget.orderLinkBar.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    'Note: Mockup exports as a static PNG image (buttons are not clickable). Use Print → Clickable PDF for live links.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF92400E),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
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
                      customPhotoBoxes: widget.customPhotoBoxes,
                      customTextBoxes: widget.customTextBoxes,
                      photoTransforms: widget.photoTransforms,
                      orderLinkBar: widget.orderLinkBar,
                      photoImages: widget.photoImages,
                      watermarkIcon: _watermarkIcon,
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
    required this.resetTick,
    required this.enabled,
    required this.style,
    required this.shape,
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
    required this.onShapeChanged,
    required this.onSizeChanged,
    required this.onColorModeChanged,
    required this.onCustomColorChanged,
    required this.onUrlChanged,
    required this.onLabelChanged,
  });

  final int resetTick;
  final bool enabled;
  final OrderLinkStyle style;
  final OrderLinkShape shape;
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
  final void Function(OrderLinkShape shape) onShapeChanged;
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
            key: ValueKey<String>('link_${type.name}-$resetTick'),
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
            key: ValueKey<String>('label_${type.name}-$resetTick'),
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
          'Shape',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: OrderLinkShape.values
              .map(
                (OrderLinkShape sh) => ChoiceChip(
                  label: Text(sh.label, style: const TextStyle(fontSize: 12)),
                  selected: sh == shape,
                  onSelected: (_) => onShapeChanged(sh),
                ),
              )
              .toList(growable: false),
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
