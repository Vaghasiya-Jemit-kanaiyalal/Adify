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
import 'editor_history.dart';

/// Immutable snapshot tracked inside the editor's undo/redo stack.
class EditorSnapshot {
  const EditorSnapshot({
    required this.title,
    required this.texts,
    required this.paletteIndex,
    this.photoShapeOverride,
    this.photoBorderWidthOverride,
  });

  final String title;
  final Map<String, String> texts;
  final int paletteIndex;
  final ShapeKind? photoShapeOverride;
  final double? photoBorderWidthOverride;

  EditorSnapshot copyWith({
    String? title,
    Map<String, String>? texts,
    int? paletteIndex,
    ShapeKind? photoShapeOverride,
    bool clearPhotoShape = false,
    double? photoBorderWidthOverride,
    bool clearPhotoBorder = false,
  }) {
    return EditorSnapshot(
      title: title ?? this.title,
      texts: texts ?? this.texts,
      paletteIndex: paletteIndex ?? this.paletteIndex,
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

  List<OrderLink> get _validatedOrderLinks {
    if (!_showOrderButtons) {
      return const <OrderLink>[];
    }
    final List<OrderLink> out = <OrderLink>[];
    void maybeAdd(OrderLinkType type, String raw) {
      final OrderLinkValidation res = OrderLinkValidator.validate(type, raw);
      if (res is ValidOrderLink) {
        out.add(OrderLink(type: type, url: res.normalizedUrl));
      }
    }

    maybeAdd(OrderLinkType.swiggy, _swiggyUrl);
    maybeAdd(OrderLinkType.zomato, _zomatoUrl);
    maybeAdd(OrderLinkType.website, _websiteUrl);
    return List<OrderLink>.unmodifiable(out);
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
        photoShapeOverride: h.current.photoShapeOverride,
        photoBorderWidthOverride: h.current.photoBorderWidthOverride,
        orderLinks: _validatedOrderLinks,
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
        photoShapeOverride: h.current.photoShapeOverride,
        photoBorderWidthOverride: h.current.photoBorderWidthOverride,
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
        photoShapeOverride: h.current.photoShapeOverride,
        photoBorderWidthOverride: h.current.photoBorderWidthOverride,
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
                ? () => setState(() => h?.undo())
                : null,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Redo',
            onPressed: (h?.canRedo ?? false)
                ? () => setState(() => h?.redo())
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
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: SceneCanvas(
                        schema: tpl.schema,
                        bindings: _currentBindings(h.current),
                        paletteOverride: h.current.paletteIndex == 0
                            ? null
                            : _palettePresets[h.current.paletteIndex],
                        photoShapeOverride: h.current.photoShapeOverride,
                        photoBorderWidthOverride:
                            h.current.photoBorderWidthOverride,
                        photoImage: _photoImage,
                        orderLinks: _validatedOrderLinks,
                        onTapOrderLink: _handleTapOrderLink,
                        dpi: 120,
                      ),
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
                                  schema: tpl.schema,
                                  snapshot: h.current,
                                  strings: strings,
                                  onChanged: _updateText,
                                ),
                              1 => _ColorsToolPanel(
                                  presets: _palettePresets,
                                  selectedIndex: h.current.paletteIndex,
                                  onSelect: _selectPalette,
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
                                  websiteUrl: _websiteUrl,
                                  swiggyUrl: _swiggyUrl,
                                  zomatoUrl: _zomatoUrl,
                                  onToggle: (bool v) =>
                                      setState(() => _showOrderButtons = v),
                                  onChanged: (OrderLinkType t, String v) {
                                    setState(() {
                                      switch (t) {
                                        case OrderLinkType.website:
                                          _websiteUrl = v;
                                        case OrderLinkType.swiggy:
                                          _swiggyUrl = v;
                                        case OrderLinkType.zomato:
                                          _zomatoUrl = v;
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
    required this.schema,
    required this.snapshot,
    required this.strings,
    required this.onChanged,
  });

  final TemplateSchema schema;
  final EditorSnapshot snapshot;
  final AppStrings strings;
  final void Function(String key, String value) onChanged;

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
      ('menu.item1', 'Menu item 1', false),
      ('menu.item2', 'Menu item 2', false),
      ('menu.item3', 'Menu item 3', false),
    ];

    final List<(String, String, bool)> visibleFields = allFields
        .where(((String, String, bool) f) => usedBinds.contains(f.$1))
        .toList(growable: false);

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: visibleFields.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (BuildContext context, int index) {
        final (String key, String label, bool multiline) = visibleFields[index];
        final String currentValue = snapshot.texts[key] ?? fallbacks[key] ?? '';
        return TextFormField(
          key: ValueKey<String>(multiline ? key : '$key-$currentValue'),
          initialValue: currentValue,
          maxLines: multiline ? 5 : 1,
          keyboardType:
              multiline ? TextInputType.multiline : TextInputType.text,
          textInputAction:
              multiline ? TextInputAction.newline : TextInputAction.done,
          decoration: InputDecoration(
            labelText: label,
            alignLabelWithHint: multiline,
          ),
          onFieldSubmitted: multiline ? null : (String v) => onChanged(key, v),
          onChanged: multiline ? (String v) => onChanged(key, v) : null,
        );
      },
    );
  }
}

class _ColorsToolPanel extends StatelessWidget {
  const _ColorsToolPanel({
    required this.presets,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<ColorPalette> presets;
  final int selectedIndex;
  final void Function(int index) onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      scrollDirection: Axis.horizontal,
      itemCount: presets.length,
      separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
      itemBuilder: (BuildContext context, int index) {
        final ColorPalette p = presets[index];
        final bool selected = index == selectedIndex;
        return InkWell(
          borderRadius: BorderRadius.circular(AppRadii.control),
          onTap: () => onSelect(index),
          child: Container(
            width: 84,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(
                color: selected ? AppTheme.brandIndigo : AppTheme.borderStrong,
                width: selected ? 2.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    color: Color(
                      0xFF000000 | ContrastResolver.parseHexColor(p.primary),
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  height: 16,
                  decoration: BoxDecoration(
                    color: Color(
                      0xFF000000 | ContrastResolver.parseHexColor(p.accent),
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
    required this.photoShapeOverride,
    required this.photoBorderWidthOverride,
    required this.photoImage,
    required this.applyWatermark,
    required this.onExportPrint,
    required this.onExportMockup,
  });

  final TemplateSchema schema;
  final TemplateBindings bindings;
  final ColorPalette? paletteOverride;
  final ShapeKind? photoShapeOverride;
  final double? photoBorderWidthOverride;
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
      photoShapeOverride: widget.photoShapeOverride,
      photoBorderWidthOverride: widget.photoBorderWidthOverride,
      emitImagePlaceholders: true,
      dpi: 96,
    );
    final RenderScene frontScene = buildCompanionFrontScene(
      schema: widget.schema,
      bindings: widget.bindings,
      paletteOverride: widget.paletteOverride,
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
    required this.websiteUrl,
    required this.swiggyUrl,
    required this.zomatoUrl,
    required this.onToggle,
    required this.onChanged,
  });

  final bool enabled;
  final String websiteUrl;
  final String swiggyUrl;
  final String zomatoUrl;
  final void Function(bool value) onToggle;
  final void Function(OrderLinkType type, String value) onChanged;

  String? _errorFor(OrderLinkType type, String raw) {
    if (raw.trim().isEmpty) {
      return null;
    }
    final OrderLinkValidation res = OrderLinkValidator.validate(type, raw);
    return res is InvalidOrderLink ? res.reason : null;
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
            'Show order buttons at bottom of card',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            'Clickable redirect inside PDF exports & live preview; visual pill on PNG.',
            style: TextStyle(fontSize: 11),
          ),
          value: enabled,
          onChanged: onToggle,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          key: const ValueKey<String>('link_swiggy'),
          initialValue: swiggyUrl,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: 'Swiggy Link (https://www.swiggy.com/...)',
            prefixIcon: const Icon(Icons.delivery_dining, color: Color(0xFFFC8019)),
            errorText: _errorFor(OrderLinkType.swiggy, swiggyUrl),
          ),
          onChanged: (String v) => onChanged(OrderLinkType.swiggy, v),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          key: const ValueKey<String>('link_zomato'),
          initialValue: zomatoUrl,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: 'Zomato Link (https://www.zomato.com/...)',
            prefixIcon: const Icon(Icons.fastfood_outlined, color: Color(0xFFE23744)),
            errorText: _errorFor(OrderLinkType.zomato, zomatoUrl),
          ),
          onChanged: (String v) => onChanged(OrderLinkType.zomato, v),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          key: const ValueKey<String>('link_website'),
          initialValue: websiteUrl,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: 'Website Link (https://yourshop.com)',
            prefixIcon: const Icon(Icons.language, color: AppTheme.brandIndigo),
            errorText: _errorFor(OrderLinkType.website, websiteUrl),
          ),
          onChanged: (String v) => onChanged(OrderLinkType.website, v),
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
