import 'dart:convert';

import 'package:postermint_renderer/postermint_renderer.dart';

import '../../core/security/order_link_validator.dart';
import 'custom_photo_box.dart';
import 'custom_textbox.dart';

/// Reserved metadata key inside `SavedDesign.bindings` holding full editor
/// visual state (no Drift schema migration required).
const String kEditorStateBindingKey = '__editor_state_v1';
const int kMaxEditorStateBytes = 49152; // 48 KB strict cap (< 64 KB local limit)

/// Strictly validated snapshot of non-text editor state persisted with a saved design.
class PersistedEditorState {
  const PersistedEditorState({
    this.paletteIndex = 0,
    this.textColorOverride,
    this.layerTextColors = const <int, String>{},
    this.photoShapeOverride,
    this.photoBorderWidthOverride,
    this.photoTransforms = const <String, PhotoTransform>{},
    this.photoBinds = const <String>[],
    this.layerOffsets = const <int, LayerOffset>{},
    this.customTextBoxes = const <CustomTextBox>[],
    this.customPhotoBoxes = const <CustomPhotoBox>[],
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

  final int paletteIndex;
  final String? textColorOverride;
  final Map<int, String> layerTextColors;
  final ShapeKind? photoShapeOverride;
  final double? photoBorderWidthOverride;
  final Map<String, PhotoTransform> photoTransforms;
  final List<String> photoBinds;
  final Map<int, LayerOffset> layerOffsets;
  final List<CustomTextBox> customTextBoxes;
  final List<CustomPhotoBox> customPhotoBoxes;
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

  static String? _safeHex(Object? raw) {
    if (raw is! String || raw.trim().isEmpty) {
      return null;
    }
    try {
      ContrastResolver.parseHexColor(raw);
      return raw.trim().toUpperCase();
    } catch (_) {
      return null;
    }
  }

  static double _safeDouble(Object? raw, double fallback) {
    if (raw is num) {
      final double d = raw.toDouble();
      if (d.isFinite) {
        return d;
      }
    }
    return fallback;
  }

  static T _safeEnumByName<T extends Enum>(
    List<T> values,
    Object? raw,
    T fallback,
  ) {
    if (raw is String) {
      for (final T v in values) {
        if (v.name == raw) {
          return v;
        }
      }
    }
    return fallback;
  }

  String encodeJson() {
    final Map<String, Object?> payload = <String, Object?>{
      'v': 1,
      'p': paletteIndex.clamp(0, 20),
      if (textColorOverride != null) 'tc': textColorOverride,
      if (layerTextColors.isNotEmpty)
        'ltc': <String, String>{
          for (final MapEntry<int, String> e in layerTextColors.entries)
            e.key.toString(): e.value,
        },
      if (photoShapeOverride != null) 'ps': photoShapeOverride!.name,
      if (photoBorderWidthOverride != null) 'pb': photoBorderWidthOverride,
      if (photoTransforms.isNotEmpty)
        'pt': <String, List<double>>{
          for (final MapEntry<String, PhotoTransform> e
              in photoTransforms.entries)
            e.key: <double>[
              e.value.zoom,
              e.value.offsetX,
              e.value.offsetY,
              e.value.rotationDeg,
            ],
        },
      if (photoBinds.isNotEmpty) 'pbList': photoBinds,
      if (layerOffsets.isNotEmpty)
        'lo': <String, List<double>>{
          for (final MapEntry<int, LayerOffset> e in layerOffsets.entries)
            e.key.toString(): <double>[
              e.value.dx,
              e.value.dy,
              e.value.dw,
              e.value.dh,
            ],
        },
      if (customTextBoxes.isNotEmpty)
        'tb': customTextBoxes
            .take(CustomTextBox.maxBoxes)
            .map(
              (CustomTextBox b) => <String, Object>{
                'id': b.id,
                'text': b.text,
                'x': b.x,
                'y': b.y,
                's': b.fontSizeFrac,
                'c': b.colorHex,
              },
            )
            .toList(growable: false),
      if (customPhotoBoxes.isNotEmpty)
        'cp': customPhotoBoxes
            .take(CustomPhotoBox.maxBoxes)
            .map(
              (CustomPhotoBox b) => <String, Object>{
                'id': b.id,
                'x': b.x,
                'y': b.y,
                'w': b.w,
                'h': b.h,
                'sh': b.shape.name,
                'bw': b.borderWidthFrac,
                'bc': b.borderColorHex,
              },
            )
            .toList(growable: false),
      'lb': <String, Object?>{
        'on': showOrderButtons,
        'st': linkStyle.name,
        'sh': linkShape.name,
        'sz': linkSize.name,
        'cm': linkColorMode.name,
        if (linkCustomColorHex != null) 'cc': linkCustomColorHex,
        'wu': websiteUrl,
        'su': swiggyUrl,
        'zu': zomatoUrl,
        'wl': websiteLabel,
        'sl': swiggyLabel,
        'zl': zomatoLabel,
        if (linkRects.isNotEmpty)
          'lr': <String, List<double>>{
            for (final MapEntry<OrderLinkType, (double, double, double, double)>
                e in linkRects.entries)
              e.key.name: <double>[
                e.value.$1,
                e.value.$2,
                e.value.$3,
                e.value.$4,
              ],
          },
      },
    };
    return jsonEncode(payload);
  }

  static PersistedEditorState decodeJson(String? raw) {
    if (raw == null || raw.isEmpty || raw.length > kMaxEditorStateBytes) {
      return const PersistedEditorState();
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<Object?, Object?>) {
        return const PersistedEditorState();
      }
      final int paletteIndex =
          (decoded['p'] is int ? decoded['p'] as int : 0).clamp(0, 20);
      final String? textColorOverride = _safeHex(decoded['tc']);

      final Map<int, String> layerTextColors = <int, String>{};
      final Object? rawLtc = decoded['ltc'];
      if (rawLtc is Map<Object?, Object?>) {
        for (final MapEntry<Object?, Object?> e in rawLtc.entries) {
          final int? idx = int.tryParse(e.key?.toString() ?? '');
          final String? hex = _safeHex(e.value);
          if (idx != null && idx >= 0 && idx < 64 && hex != null) {
            layerTextColors[idx] = hex;
          }
        }
      }

      ShapeKind? photoShapeOverride;
      if (decoded['ps'] is String) {
        for (final ShapeKind s in ShapeKind.values) {
          if (s.name == decoded['ps']) {
            photoShapeOverride = s;
            break;
          }
        }
      }
      final double? photoBorderWidthOverride = decoded['pb'] is num
          ? _safeDouble(decoded['pb'], 0).clamp(0.0, 0.15)
          : null;

      final Map<String, PhotoTransform> photoTransforms =
          <String, PhotoTransform>{};
      final Object? rawPt = decoded['pt'];
      if (rawPt is Map<Object?, Object?>) {
        for (final MapEntry<Object?, Object?> e in rawPt.entries) {
          final String bind = e.key?.toString() ?? '';
          if (!TemplateValidator.allowedImageBindings.contains(bind) &&
              !CustomPhotoBox.isValidId(bind)) {
            continue;
          }
          if (e.value is List<Object?>) {
            final List<Object?> arr = e.value as List<Object?>;
            if (arr.length == 4) {
              photoTransforms[bind] = PhotoTransform(
                zoom: _safeDouble(arr[0], 1.0),
                offsetX: _safeDouble(arr[1], 0.0),
                offsetY: _safeDouble(arr[2], 0.0),
                rotationDeg: _safeDouble(arr[3], 0.0),
              ).clamped();
            }
          }
        }
      }

      final List<String> photoBinds = <String>[];
      final Object? rawPbList = decoded['pbList'];
      if (rawPbList is List<Object?>) {
        for (final Object? item in rawPbList) {
          final String bind = item?.toString() ?? '';
          if ((TemplateValidator.allowedImageBindings.contains(bind) ||
                  CustomPhotoBox.isValidId(bind)) &&
              !photoBinds.contains(bind)) {
            photoBinds.add(bind);
          }
        }
      }

      final Map<int, LayerOffset> layerOffsets = <int, LayerOffset>{};
      final Object? rawLo = decoded['lo'];
      if (rawLo is Map<Object?, Object?>) {
        for (final MapEntry<Object?, Object?> e in rawLo.entries) {
          final int? idx = int.tryParse(e.key?.toString() ?? '');
          if (idx != null && idx >= 0 && idx < 64 && e.value is List<Object?>) {
            final List<Object?> arr = e.value as List<Object?>;
            if (arr.length == 4) {
              layerOffsets[idx] = LayerOffset(
                dx: _safeDouble(arr[0], 0.0),
                dy: _safeDouble(arr[1], 0.0),
                dw: _safeDouble(arr[2], 0.0),
                dh: _safeDouble(arr[3], 0.0),
              ).clamped();
            }
          }
        }
      }

      final List<CustomTextBox> customTextBoxes = <CustomTextBox>[];
      final Object? rawTb = decoded['tb'];
      if (rawTb is List<Object?>) {
        for (final Object? item in rawTb.take(CustomTextBox.maxBoxes)) {
          if (item is Map<Object?, Object?>) {
            final String id = item['id']?.toString() ?? '';
            if (id.isEmpty || id.length > 64) {
              continue;
            }
            customTextBoxes.add(
              CustomTextBox(
                id: id,
                text: TemplateValidator.sanitizeText(
                  item['text']?.toString() ?? '',
                ),
                x: _safeDouble(item['x'], 0.5).clamp(0.05, 0.95),
                y: _safeDouble(item['y'], 0.5).clamp(0.05, 0.95),
                fontSizeFrac: _safeDouble(item['s'], 0.06).clamp(0.025, 0.25),
                colorHex: _safeHex(item['c']) ?? '#FACC15',
              ),
            );
          }
        }
      }

      final List<CustomPhotoBox> customPhotoBoxes = <CustomPhotoBox>[];
      final Object? rawCp = decoded['cp'];
      if (rawCp is List<Object?>) {
        for (final Object? item in rawCp.take(CustomPhotoBox.maxBoxes)) {
          if (item is Map<Object?, Object?>) {
            final String id = item['id']?.toString() ?? '';
            if (!CustomPhotoBox.isValidId(id) ||
                customPhotoBoxes.any((CustomPhotoBox b) => b.id == id)) {
              continue;
            }
            customPhotoBoxes.add(
              CustomPhotoBox(
                id: id,
                x: _safeDouble(item['x'], 0.5).clamp(0.04, 0.96),
                y: _safeDouble(item['y'], 0.5).clamp(0.04, 0.96),
                w: _safeDouble(item['w'], 0.30).clamp(0.08, 0.95),
                h: _safeDouble(item['h'], 0.30).clamp(0.08, 0.95),
                shape: _safeEnumByName(
                  CustomPhotoBox.allowedShapes,
                  item['sh'],
                  ShapeKind.circle,
                ),
                borderWidthFrac: _safeDouble(item['bw'], 0.025).clamp(0.0, 0.08),
                borderColorHex: _safeHex(item['bc']) ?? '#FFFFFF',
              ),
            );
          }
        }
      }

      bool showOrderButtons = false;
      OrderLinkStyle linkStyle = OrderLinkStyle.button;
      OrderLinkShape linkShape = OrderLinkShape.pill;
      OrderLinkSize linkSize = OrderLinkSize.medium;
      OrderLinkColorMode linkColorMode = OrderLinkColorMode.matchCard;
      String? linkCustomColorHex;
      String websiteUrl = '';
      String swiggyUrl = '';
      String zomatoUrl = '';
      String websiteLabel = '';
      String swiggyLabel = '';
      String zomatoLabel = '';
      final Map<OrderLinkType, (double, double, double, double)> linkRects =
          <OrderLinkType, (double, double, double, double)>{};

      final Object? rawLb = decoded['lb'];
      if (rawLb is Map<Object?, Object?>) {
        showOrderButtons = rawLb['on'] == true;
        linkStyle = _safeEnumByName(
          OrderLinkStyle.values,
          rawLb['st'],
          OrderLinkStyle.button,
        );
        linkShape = _safeEnumByName(
          OrderLinkShape.values,
          rawLb['sh'],
          OrderLinkShape.pill,
        );
        linkSize = _safeEnumByName(
          OrderLinkSize.values,
          rawLb['sz'],
          OrderLinkSize.medium,
        );
        linkColorMode = _safeEnumByName(
          OrderLinkColorMode.values,
          rawLb['cm'],
          OrderLinkColorMode.matchCard,
        );
        linkCustomColorHex = _safeHex(rawLb['cc']);
        websiteUrl = rawLb['wu'] is String ? rawLb['wu'] as String : '';
        swiggyUrl = rawLb['su'] is String ? rawLb['su'] as String : '';
        zomatoUrl = rawLb['zu'] is String ? rawLb['zu'] as String : '';
        websiteLabel = rawLb['wl'] is String ? rawLb['wl'] as String : '';
        swiggyLabel = rawLb['sl'] is String ? rawLb['sl'] as String : '';
        zomatoLabel = rawLb['zl'] is String ? rawLb['zl'] as String : '';
        final Object? rawLr = rawLb['lr'];
        if (rawLr is Map<Object?, Object?>) {
          for (final OrderLinkType t in OrderLinkType.values) {
            final Object? val = rawLr[t.name];
            if (val is List<Object?> && val.length == 4) {
              linkRects[t] = (
                _safeDouble(val[0], 0.05).clamp(0.0, 0.95),
                _safeDouble(val[1], 0.85).clamp(0.0, 0.95),
                _safeDouble(val[2], 0.4).clamp(0.08, 1.0),
                _safeDouble(val[3], 0.07).clamp(0.03, 0.45),
              );
            }
          }
        }
      }

      return PersistedEditorState(
        paletteIndex: paletteIndex,
        textColorOverride: textColorOverride,
        layerTextColors: layerTextColors,
        photoShapeOverride: photoShapeOverride,
        photoBorderWidthOverride: photoBorderWidthOverride,
        photoTransforms: photoTransforms,
        photoBinds: photoBinds,
        layerOffsets: layerOffsets,
        customTextBoxes: customTextBoxes,
        customPhotoBoxes: customPhotoBoxes,
        showOrderButtons: showOrderButtons,
        linkStyle: linkStyle,
        linkShape: linkShape,
        linkSize: linkSize,
        linkColorMode: linkColorMode,
        linkCustomColorHex: linkCustomColorHex,
        websiteUrl: websiteUrl,
        swiggyUrl: swiggyUrl,
        zomatoUrl: zomatoUrl,
        websiteLabel: websiteLabel,
        swiggyLabel: swiggyLabel,
        zomatoLabel: zomatoLabel,
        linkRects: linkRects,
      );
    } catch (_) {
      return const PersistedEditorState();
    }
  }
}
