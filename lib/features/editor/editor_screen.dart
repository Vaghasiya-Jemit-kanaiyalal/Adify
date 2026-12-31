import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/contracts/models.dart';
import '../consent/consent_sheet.dart';
import '../export/export_service.dart';
import '../export/photo_validator.dart';
import '../gallery/scene_canvas.dart';
import 'editor_history.dart';

/// Immutable snapshot tracked inside the editor's undo/redo stack.
class EditorSnapshot {
  const EditorSnapshot({
    required this.title,
    required this.texts,
    required this.paletteIndex,
  });

  final String title;
  final Map<String, String> texts;
  final int paletteIndex;

  EditorSnapshot copyWith({
    String? title,
    Map<String, String>? texts,
    int? paletteIndex,
  }) {
    return EditorSnapshot(
      title: title ?? this.title,
      texts: texts ?? this.texts,
      paletteIndex: paletteIndex ?? this.paletteIndex,
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! EditorSnapshot) {
      return false;
    }
    if (other.title != title ||
        other.paletteIndex != paletteIndex ||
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
  int get hashCode => Object.hash(title, paletteIndex, texts.length);
}

/// Phase 3 full editor:
/// - Canvas on top
/// - Always-visible undo/redo + save + export controls
/// - Contextual bottom panel (Text, Colors, Photo)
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
      background: '#B91C1C',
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
      primary: '#18181B',
      accent: '#EF4444',
      text: '#FFFFFF',
      background: '#18181B',
    ),
  ];

  final ExportService _exportService = const ExportService();
  final ImagePicker _picker = ImagePicker();

  TemplateCatalogItem? _template;
  EditorHistory<EditorSnapshot>? _history;
  ui.Image? _photoImage;
  String? _designId;
  int _revision = 0;
  int _activeTool = 0; // 0 = Text, 1 = Colors, 2 = Photo
  bool _saving = false;
  bool _exporting = false;
  bool _initialized = false;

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
    final Map<String, String> initialTexts = <String, String>{
      'business.name':
          existing?.bindings['business.name'] ?? (business?.name ?? 'Spice Bite'),
      'business.tagline':
          existing?.bindings['business.tagline'] ??
              (business?.tagline ?? 'Fresh & Hot'),
      'business.phone':
          existing?.bindings['business.phone'] ??
              (business?.phone ?? '+91 98XXX XXXXX'),
      'business.address':
          existing?.bindings['business.address'] ??
              (business?.address ?? 'Main Market Road'),
      'offer.headline': existing?.bindings['offer.headline'] ?? 'Weekend Special',
      'offer.price': existing?.bindings['offer.price'] ?? '₹99',
      'offer.subtext':
          existing?.bindings['offer.subtext'] ?? 'Order fresh fast food today',
      'menu.item1': existing?.bindings['menu.item1'] ?? 'Classic Cheese Pizza',
      'cta.label': existing?.bindings['cta.label'] ?? 'Order Now',
    };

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
    next[key] = TemplateValidator.sanitizeText(value);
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
      final SavedDesign saved = await ref.read(designRepositoryProvider).saveDesign(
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

  Future<void> _export(ExportFormat format) async {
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
        bindings: TemplateBindings(
          texts: h.current.texts,
          imageAssetIds: _photoImage != null
              ? const <String, String>{'photo': 'local_picked_photo'}
              : const <String, String>{},
        ),
        paletteOverride: h.current.paletteIndex == 0
            ? null
            : _palettePresets[h.current.paletteIndex],
        photoImage: _photoImage,
        applyWatermark: !isPro,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Exported ${result.fileName} (${result.pixelWidth}x${result.pixelHeight} px)',
            ),
            action: SnackBarAction(
              label: 'Share',
              onPressed: () => _exportService.shareExport(result),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Export failed. Try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  void _showExportSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Export (300 DPI)',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _export(ExportFormat.png);
                },
                icon: const Icon(Icons.image_outlined),
                label: const Text('Export PNG (WhatsApp / Digital)'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _export(ExportFormat.pdf);
                },
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Export Print PDF (300 DPI raster)'),
              ),
            ],
          ),
        ),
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
                        bindings: TemplateBindings(
                          texts: h.current.texts,
                          imageAssetIds: _photoImage != null
                              ? const <String, String>{'photo': 'local_picked'}
                              : const <String, String>{},
                        ),
                        paletteOverride: h.current.paletteIndex == 0
                            ? null
                            : _palettePresets[h.current.paletteIndex],
                        photoImage: _photoImage,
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
                        SegmentedButton<int>(
                          segments: const <ButtonSegment<int>>[
                            ButtonSegment<int>(
                              value: 0,
                              icon: Icon(Icons.text_fields),
                              label: Text('Text'),
                            ),
                            ButtonSegment<int>(
                              value: 1,
                              icon: Icon(Icons.palette_outlined),
                              label: Text('Colors'),
                            ),
                            ButtonSegment<int>(
                              value: 2,
                              icon: Icon(Icons.photo_outlined),
                              label: Text('Photo'),
                            ),
                          ],
                          selected: <int>{_activeTool},
                          onSelectionChanged: (Set<int> s) {
                            setState(() => _activeTool = s.first);
                          },
                        ),
                        const Divider(height: 16),
                        Expanded(
                          child: switch (_activeTool) {
                            0 => _TextToolPanel(
                                snapshot: h.current,
                                strings: strings,
                                onChanged: _updateText,
                              ),
                            1 => _ColorsToolPanel(
                                presets: _palettePresets,
                                selectedIndex: h.current.paletteIndex,
                                onSelect: _selectPalette,
                              ),
                            _ => _PhotoToolPanel(
                                hasPhoto: _photoImage != null,
                                onPick: _pickPhoto,
                                onRemove: () => setState(() {
                                  _photoImage?.dispose();
                                  _photoImage = null;
                                }),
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
    required this.snapshot,
    required this.strings,
    required this.onChanged,
  });

  final EditorSnapshot snapshot;
  final AppStrings strings;
  final void Function(String key, String value) onChanged;

  @override
  Widget build(BuildContext context) {
    final List<(String, String)> fields = <(String, String)>[
      ('business.name', strings.shopNameLabel),
      ('business.tagline', strings.taglineLabel),
      ('business.phone', strings.phoneLabel),
      ('business.address', strings.addressLabel),
      ('offer.headline', strings.offerHeadlineLabel),
      ('offer.price', strings.offerPriceLabel),
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: fields.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (BuildContext context, int index) {
        final (String key, String label) = fields[index];
        return TextFormField(
          key: ValueKey<String>('$key-${snapshot.texts[key] ?? ''}'),
          initialValue: snapshot.texts[key] ?? '',
          decoration: InputDecoration(labelText: label),
          onFieldSubmitted: (String v) => onChanged(key, v),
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
                color: selected ? AppTheme.brandIndigo : const Color(0xFFD1D5DB),
                width: selected ? 3 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    color: Color(0xFF000000 | ContrastResolver.parseHexColor(p.primary)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  height: 16,
                  decoration: BoxDecoration(
                    color: Color(0xFF000000 | ContrastResolver.parseHexColor(p.accent)),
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
    required this.onPick,
    required this.onRemove,
  });

  final bool hasPhoto;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ElevatedButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Choose JPEG / PNG / WebP (max 10 MB)'),
          ),
          if (hasPhoto) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remove photo'),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            'SVG blocked. GPS/EXIF metadata is stripped server-side on cloud upload.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.inkMuted,
                ),
          ),
        ],
      ),
    );
  }
}
