import 'dart:convert';

import 'template_schema.dart';

/// Strict validator enforcing identical bounds to server-side `publish-template`
/// (prevents DoS, OOM on 3 GB RAM phones, font traversal, and URL injection).
class TemplateValidator {
  const TemplateValidator._();

  static const int supportedSchemaVersion = 1;
  static const int maxTemplateBytes = 65536; // 64 KB UTF-8
  static const int maxNestingDepth = 8;
  static const int maxLayers = 64;
  static const int maxTextLength = 500;
  static const double maxDimensionMm = 1000.0;
  static const double maxDimensionPx = 4096.0;
  static const double maxBleedMm = 10.0;
  static const double maxBleedPx = 200.0;
  static const double minBoxCoord = -0.2;
  static const double maxBoxCoord = 1.2;
  static const double maxBoxSize = 1.4;
  static const double maxOutputPixels = 16777216; // 4096 x 4096 pixel cap
  static const int maxLinesLimit = 12;
  static const double minAllowedFontSize = 6.0;
  static const double maxAllowedFontSize = 240.0;
  static const double maxCornerRadiusFraction = 0.5;
  static const double maxRotationDeg = 180.0;
  static const double maxBorderWidthFraction = 0.15;

  /// Explicit allowlist of geometric clip/vector shapes.
  static const Set<String> allowedShapes = <String>{
    'rect',
    'rounded',
    'circle',
    'diamond',
    'hexagon',
    'arch',
    'pill',
    'starburst',
    'checker',
    'sunburst',
  };

  /// Explicit allowlist of fonts bundled/verified by PosterMint.
  /// Prevents path traversal (e.g. `../../system/evil.ttf`).
  static const Set<String> allowedFonts = <String>{
    'Baloo',
    'NotoSans',
    'NotoSansDevanagari',
    'NotoSansGujarati',
  };

  /// Explicit allowlist of image binding keys.
  static const Set<String> allowedImageBindings = <String>{
    'photo',
    'secondaryPhoto',
    'business.logo',
  };

  /// Explicit allowlist of text binding keys.
  static const Set<String> allowedTextBindings = <String>{
    'business.name',
    'business.tagline',
    'business.phone',
    'business.address',
    'business.hours',
    'offer.headline',
    'offer.subtext',
    'offer.price',
    'offer.code',
    'menu.item1',
    'menu.item2',
    'menu.item3',
    'menu.cat1',
    'menu.cat2',
    'menu.cat3',
    'menu.cat4',
    'menu.col1',
    'menu.col2',
    'menu.col3',
    'menu.col4',
    'menu.prices1',
    'menu.prices2',
    'menu.prices3',
    'menu.prices4',
    'cta.label',
  };

  /// Derived color tokens resolved deterministically via [ColorPalette.resolve].
  static const Set<String> allowedColorTokens = <String>{
    r'$primary',
    r'$primaryText',
    r'$accent',
    r'$accentText',
    r'$text',
    r'$background',
    r'$backgroundText',
  };

  static const Set<String> _rootKeys = <String>{
    'schemaVersion',
    'size',
    'colors',
    'layers',
  };

  static const Set<String> _sizeKeys = <String>{'w', 'h', 'unit', 'bleed'};
  static const Set<String> _colorKeys = <String>{
    'primary',
    'accent',
    'text',
    'background',
  };
  static const Set<String> _rectKeys = <String>{
    'type',
    'box',
    'fill',
    'cornerRadius',
    'shape',
    'rotationDeg',
    'borderColor',
    'borderWidth',
  };
  static const Set<String> _imageKeys = <String>{
    'type',
    'bind',
    'box',
    'fit',
    'shape',
    'borderColor',
    'borderWidth',
  };
  static const Set<String> _textKeys = <String>{
    'type',
    'bind',
    'box',
    'color',
    'font',
    'maxLines',
    'autoFit',
    'align',
    'minFontSize',
    'maxFontSize',
    'fallbackText',
  };

  static final RegExp _hexColorRegex = RegExp(r'^#[0-9A-Fa-f]{6}$');
  static final RegExp _unsafeAssetIdRegex = RegExp(r'(:\/\/|\.\.|[\\])');
  // Strips ASCII control chars (except \n) and Unicode bidi spoofing overrides,
  // while preserving ZWJ (U+200D) and ZWNJ (U+200C) for Hindi/Gujarati shaping.
  static final RegExp _disallowedTextCharsRegex = RegExp(
    r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F\u202A-\u202E\u2066-\u2069]',
  );

  /// Parses and validates a raw UTF-8 JSON template string.
  static TemplateSchema parseJson(String rawJson, {int exportDpi = 300}) {
    final int byteLength = utf8.encode(rawJson).length;
    if (byteLength > maxTemplateBytes) {
      throw TemplateValidationException(
        'TEMPLATE_TOO_LARGE',
        'Template exceeds max size of $maxTemplateBytes bytes ($byteLength)',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException catch (e) {
      throw TemplateValidationException('INVALID_JSON', e.message);
    }

    return validateMap(decoded, exportDpi: exportDpi);
  }

  /// Validates a decoded JSON object tree into an immutable [TemplateSchema].
  static TemplateSchema validateMap(Object? raw, {int exportDpi = 300}) {
    _checkNestingDepth(raw, 1, r'$');

    final Map<String, Object?> root = _requireObject(raw, r'$', _rootKeys);
    final int version = _requireInt(root['schemaVersion'], 'schemaVersion');
    if (version != supportedSchemaVersion) {
      throw TemplateValidationException(
        'UNSUPPORTED_SCHEMA_VERSION',
        'Expected schemaVersion $supportedSchemaVersion, got $version',
        path: 'schemaVersion',
      );
    }

    final CanvasSize size = _parseSize(root['size'], exportDpi: exportDpi);
    final ColorPalette colors = _parseColors(root['colors']);

    final Object? rawLayers = root['layers'];
    if (rawLayers is! List<Object?>) {
      throw const TemplateValidationException(
        'INVALID_TYPE',
        'Expected layers array',
        path: 'layers',
      );
    }
    if (rawLayers.isEmpty || rawLayers.length > maxLayers) {
      throw TemplateValidationException(
        'INVALID_LAYER_COUNT',
        'layers length must be between 1 and $maxLayers (got ${rawLayers.length})',
        path: 'layers',
      );
    }

    final List<TemplateLayer> layers = <TemplateLayer>[];
    for (int i = 0; i < rawLayers.length; i++) {
      layers.add(_parseLayer(rawLayers[i], 'layers[$i]'));
    }

    return TemplateSchema(
      schemaVersion: version,
      size: size,
      colors: colors,
      layers: List<TemplateLayer>.unmodifiable(layers),
    );
  }

  /// Sanitizes user-supplied text before rendering (max length + control/bidi strip).
  static String sanitizeText(String input) {
    final String stripped = input.replaceAll(_disallowedTextCharsRegex, '');
    if (stripped.length <= maxTextLength) {
      return stripped;
    }
    int cut = maxTextLength;
    final int lastUnit = stripped.codeUnitAt(cut - 1);
    if (lastUnit >= 0xD800 && lastUnit <= 0xDBFF) {
      cut -= 1;
    }
    return stripped.substring(0, cut);
  }

  /// Validates an opaque asset identifier (rejects URLs, backslashes, `..`).
  static String validateAssetId(String assetId, {String path = 'assetId'}) {
    final String trimmed = assetId.trim();
    if (trimmed.isEmpty ||
        trimmed.length > 200 ||
        _unsafeAssetIdRegex.hasMatch(trimmed)) {
      throw TemplateValidationException(
        'INVALID_ASSET_REF',
        'Asset reference must be an opaque owned/public ID, not a URL or traversal path',
        path: path,
      );
    }
    return trimmed;
  }

  static void _checkNestingDepth(Object? node, int depth, String path) {
    if (depth > maxNestingDepth) {
      throw TemplateValidationException(
        'MAX_DEPTH_EXCEEDED',
        'JSON nesting exceeds max depth of $maxNestingDepth',
        path: path,
      );
    }
    if (node is Map<Object?, Object?>) {
      for (final MapEntry<Object?, Object?> entry in node.entries) {
        final String key = entry.key?.toString() ?? '';
        if (key == '__proto__' || key == 'constructor' || key == 'prototype') {
          throw TemplateValidationException(
            'FORBIDDEN_KEY',
            'Key "$key" is not allowed',
            path: path,
          );
        }
        _checkNestingDepth(entry.value, depth + 1, '$path.$key');
      }
    } else if (node is List<Object?>) {
      for (int i = 0; i < node.length; i++) {
        _checkNestingDepth(node[i], depth + 1, '$path[$i]');
      }
    }
  }

  static CanvasSize _parseSize(Object? raw, {required int exportDpi}) {
    final Map<String, Object?> map = _requireObject(raw, 'size', _sizeKeys);
    final String unitStr = _requireString(map['unit'], 'size.unit');
    final CanvasUnit unit;
    switch (unitStr) {
      case 'mm':
        unit = CanvasUnit.mm;
        break;
      case 'px':
        unit = CanvasUnit.px;
        break;
      default:
        throw TemplateValidationException(
          'INVALID_UNIT',
          'Unsupported unit "$unitStr" (expected mm or px)',
          path: 'size.unit',
        );
    }

    final double w = _requireFiniteDouble(map['w'], 'size.w');
    final double h = _requireFiniteDouble(map['h'], 'size.h');
    final double bleed = _requireFiniteDouble(map['bleed'], 'size.bleed');

    final double maxDim = unit == CanvasUnit.mm ? maxDimensionMm : maxDimensionPx;
    final double maxBleed = unit == CanvasUnit.mm ? maxBleedMm : maxBleedPx;

    if (w <= 0 || w > maxDim || h <= 0 || h > maxDim) {
      throw TemplateValidationException(
        'DIMENSION_OUT_OF_RANGE',
        'Canvas dimensions must be > 0 and <= $maxDim $unitStr',
        path: 'size',
      );
    }
    if (bleed < 0 || bleed > maxBleed) {
      throw TemplateValidationException(
        'BLEED_OUT_OF_RANGE',
        'Bleed must be between 0 and $maxBleed $unitStr',
        path: 'size.bleed',
      );
    }

    final CanvasSize size = CanvasSize(w: w, h: h, unit: unit, bleed: bleed);
    final PixelSize px = size.toPixelSize(dpi: exportDpi);
    final double totalPixels = px.width.toDouble() * px.height.toDouble();
    if (px.width <= 0 || px.height <= 0 || totalPixels > maxOutputPixels) {
      throw TemplateValidationException(
        'PIXEL_CAP_EXCEEDED',
        'Rendered output ${px.width}x${px.height} exceeds max pixel cap',
        path: 'size',
      );
    }
    return size;
  }

  static ColorPalette _parseColors(Object? raw) {
    final Map<String, Object?> map = _requireObject(raw, 'colors', _colorKeys);
    final String primary = _requireHexColor(map['primary'], 'colors.primary');
    final String accent = _requireHexColor(map['accent'], 'colors.accent');
    final String text = _requireHexColor(map['text'], 'colors.text');
    final String background = map.containsKey('background')
        ? _requireHexColor(map['background'], 'colors.background')
        : '#FFFFFF';
    return ColorPalette(
      primary: primary,
      accent: accent,
      text: text,
      background: background,
    );
  }

  static TemplateLayer _parseLayer(Object? raw, String path) {
    if (raw is! Map<Object?, Object?>) {
      throw TemplateValidationException(
        'INVALID_TYPE',
        'Layer must be an object',
        path: path,
      );
    }
    final String type = _requireString(raw['type'], '$path.type');
    switch (type) {
      case 'rect':
        final Map<String, Object?> map = _requireObject(raw, path, _rectKeys);
        final FractionalBox box = _parseBox(map['box'], '$path.box');
        final String fill = _requireColorOrToken(map['fill'], '$path.fill');
        final double radius = map.containsKey('cornerRadius')
            ? _requireFiniteDouble(map['cornerRadius'], '$path.cornerRadius')
            : 0.0;
        if (radius < 0 || radius > maxCornerRadiusFraction) {
          throw TemplateValidationException(
            'CORNER_RADIUS_OUT_OF_RANGE',
            'cornerRadius fraction must be between 0 and $maxCornerRadiusFraction',
            path: '$path.cornerRadius',
          );
        }
        final ShapeKind shape = _parseShape(map['shape'], '$path.shape');
        final double rotationDeg = map.containsKey('rotationDeg')
            ? _requireFiniteDouble(map['rotationDeg'], '$path.rotationDeg')
            : 0.0;
        if (rotationDeg < -maxRotationDeg || rotationDeg > maxRotationDeg) {
          throw const TemplateValidationException(
            'ROTATION_OUT_OF_RANGE',
            'rotationDeg must be between -$maxRotationDeg and $maxRotationDeg',
          );
        }
        final String? borderColor = map.containsKey('borderColor')
            ? _requireColorOrToken(map['borderColor'], '$path.borderColor')
            : null;
        final double borderWidth = map.containsKey('borderWidth')
            ? _requireFiniteDouble(map['borderWidth'], '$path.borderWidth')
            : 0.0;
        if (borderWidth < 0 || borderWidth > maxBorderWidthFraction) {
          throw const TemplateValidationException(
            'BORDER_WIDTH_OUT_OF_RANGE',
            'borderWidth fraction must be between 0 and $maxBorderWidthFraction',
          );
        }
        return RectLayer(
          box: box,
          fill: fill,
          cornerRadius: radius,
          shape: shape,
          rotationDeg: rotationDeg,
          borderColor: borderColor,
          borderWidth: borderWidth,
        );

      case 'image':
        final Map<String, Object?> map = _requireObject(raw, path, _imageKeys);
        final FractionalBox box = _parseBox(map['box'], '$path.box');
        final String bind = _requireString(map['bind'], '$path.bind');
        if (!allowedImageBindings.contains(bind)) {
          throw TemplateValidationException(
            'INVALID_BIND',
            'Image bind "$bind" is not allowlisted',
            path: '$path.bind',
          );
        }
        final String fitStr = _requireString(map['fit'], '$path.fit');
        final ImageFit fit;
        switch (fitStr) {
          case 'cover':
            fit = ImageFit.cover;
            break;
          case 'contain':
            fit = ImageFit.contain;
            break;
          default:
            throw TemplateValidationException(
              'INVALID_FIT',
              'Unsupported fit "$fitStr"',
              path: '$path.fit',
            );
        }
        final ShapeKind shape = _parseShape(map['shape'], '$path.shape');
        final String? borderColor = map.containsKey('borderColor')
            ? _requireColorOrToken(map['borderColor'], '$path.borderColor')
            : null;
        final double borderWidth = map.containsKey('borderWidth')
            ? _requireFiniteDouble(map['borderWidth'], '$path.borderWidth')
            : 0.0;
        if (borderWidth < 0 || borderWidth > maxBorderWidthFraction) {
          throw const TemplateValidationException(
            'BORDER_WIDTH_OUT_OF_RANGE',
            'borderWidth fraction must be between 0 and $maxBorderWidthFraction',
          );
        }
        return ImageLayer(
          box: box,
          bind: bind,
          fit: fit,
          shape: shape,
          borderColor: borderColor,
          borderWidth: borderWidth,
        );

      case 'text':
        final Map<String, Object?> map = _requireObject(raw, path, _textKeys);
        final FractionalBox box = _parseBox(map['box'], '$path.box');
        final String bind = _requireString(map['bind'], '$path.bind');
        if (!allowedTextBindings.contains(bind)) {
          throw TemplateValidationException(
            'INVALID_BIND',
            'Text bind "$bind" is not allowlisted',
            path: '$path.bind',
          );
        }
        final String color = _requireColorOrToken(map['color'], '$path.color');
        final String font = _requireString(map['font'], '$path.font');
        if (!allowedFonts.contains(font)) {
          throw TemplateValidationException(
            'INVALID_FONT',
            'Font "$font" is not allowlisted',
            path: '$path.font',
          );
        }
        final int maxLines = _requireInt(map['maxLines'], '$path.maxLines');
        if (maxLines < 1 || maxLines > maxLinesLimit) {
          throw TemplateValidationException(
            'MAX_LINES_OUT_OF_RANGE',
            'maxLines must be between 1 and $maxLinesLimit',
            path: '$path.maxLines',
          );
        }
        final bool autoFit = _requireBool(map['autoFit'], '$path.autoFit');
        final TextAlignMode align = _parseAlign(map['align'], '$path.align');
        final double minFontSize = map.containsKey('minFontSize')
            ? _requireFiniteDouble(map['minFontSize'], '$path.minFontSize')
            : 10.0;
        final double maxFontSize = map.containsKey('maxFontSize')
            ? _requireFiniteDouble(map['maxFontSize'], '$path.maxFontSize')
            : 96.0;
        if (minFontSize < minAllowedFontSize ||
            maxFontSize > maxAllowedFontSize ||
            minFontSize > maxFontSize) {
          throw TemplateValidationException(
            'FONT_SIZE_OUT_OF_RANGE',
            'Font size bounds must satisfy $minAllowedFontSize <= min <= max <= $maxAllowedFontSize',
            path: path,
          );
        }
        final String fallbackText = map.containsKey('fallbackText')
            ? sanitizeText(
                _requireString(map['fallbackText'], '$path.fallbackText'),
              )
            : '';
        return TextLayer(
          box: box,
          bind: bind,
          color: color,
          font: font,
          maxLines: maxLines,
          autoFit: autoFit,
          align: align,
          minFontSize: minFontSize,
          maxFontSize: maxFontSize,
          fallbackText: fallbackText,
        );

      default:
        throw TemplateValidationException(
          'INVALID_LAYER_TYPE',
          'Unsupported layer type "$type"',
          path: '$path.type',
        );
    }
  }

  static FractionalBox _parseBox(Object? raw, String path) {
    if (raw is! List<Object?> || raw.length != 4) {
      throw TemplateValidationException(
        'INVALID_BOX',
        'box must be an array of 4 finite numbers [x, y, w, h]',
        path: path,
      );
    }
    final double x = _requireFiniteDouble(raw[0], '$path[0]');
    final double y = _requireFiniteDouble(raw[1], '$path[1]');
    final double w = _requireFiniteDouble(raw[2], '$path[2]');
    final double h = _requireFiniteDouble(raw[3], '$path[3]');
    if (x < minBoxCoord ||
        x > maxBoxCoord ||
        y < minBoxCoord ||
        y > maxBoxCoord ||
        w <= 0 ||
        w > maxBoxSize ||
        h <= 0 ||
        h > maxBoxSize) {
      throw TemplateValidationException(
        'BOX_OUT_OF_RANGE',
        'box coordinates/size out of safe bounds [$x, $y, $w, $h]',
        path: path,
      );
    }
    return FractionalBox(x: x, y: y, w: w, h: h);
  }

  static ShapeKind _parseShape(Object? raw, String path) {
    if (raw == null) {
      return ShapeKind.rect;
    }
    final String value = _requireString(raw, path);
    switch (value) {
      case 'rect':
        return ShapeKind.rect;
      case 'rounded':
        return ShapeKind.rounded;
      case 'circle':
        return ShapeKind.circle;
      case 'diamond':
        return ShapeKind.diamond;
      case 'hexagon':
        return ShapeKind.hexagon;
      case 'arch':
        return ShapeKind.arch;
      case 'pill':
        return ShapeKind.pill;
      case 'starburst':
        return ShapeKind.starburst;
      case 'checker':
        return ShapeKind.checker;
      case 'sunburst':
        return ShapeKind.sunburst;
      default:
        throw TemplateValidationException(
          'INVALID_SHAPE',
          'Unsupported shape "$value"',
          path: path,
        );
    }
  }

  static TextAlignMode _parseAlign(Object? raw, String path) {
    if (raw == null) {
      return TextAlignMode.left;
    }
    final String value = _requireString(raw, path);
    switch (value) {
      case 'left':
        return TextAlignMode.left;
      case 'center':
        return TextAlignMode.center;
      case 'right':
        return TextAlignMode.right;
      default:
        throw TemplateValidationException(
          'INVALID_ALIGN',
          'Unsupported text align "$value"',
          path: path,
        );
    }
  }

  static Map<String, Object?> _requireObject(
    Object? raw,
    String path,
    Set<String> allowedKeys,
  ) {
    if (raw is! Map<Object?, Object?>) {
      throw TemplateValidationException(
        'INVALID_TYPE',
        'Expected JSON object',
        path: path,
      );
    }
    final Map<String, Object?> out = <String, Object?>{};
    for (final MapEntry<Object?, Object?> entry in raw.entries) {
      if (entry.key is! String) {
        throw TemplateValidationException(
          'INVALID_KEY',
          'Object keys must be strings',
          path: path,
        );
      }
      final String key = entry.key as String;
      if (!allowedKeys.contains(key)) {
        throw TemplateValidationException(
          'UNKNOWN_KEY',
          'Unexpected key "$key"',
          path: '$path.$key',
        );
      }
      out[key] = entry.value;
    }
    return out;
  }

  static String _requireString(Object? raw, String path) {
    if (raw is! String) {
      throw TemplateValidationException(
        'INVALID_TYPE',
        'Expected string',
        path: path,
      );
    }
    return raw;
  }

  static int _requireInt(Object? raw, String path) {
    if (raw is! int) {
      throw TemplateValidationException(
        'INVALID_TYPE',
        'Expected integer',
        path: path,
      );
    }
    return raw;
  }

  static bool _requireBool(Object? raw, String path) {
    if (raw is! bool) {
      throw TemplateValidationException(
        'INVALID_TYPE',
        'Expected boolean',
        path: path,
      );
    }
    return raw;
  }

  static double _requireFiniteDouble(Object? raw, String path) {
    if (raw is! num) {
      throw TemplateValidationException(
        'INVALID_TYPE',
        'Expected finite number',
        path: path,
      );
    }
    final double value = raw.toDouble();
    if (!value.isFinite) {
      throw TemplateValidationException(
        'NON_FINITE_NUMBER',
        'Number must be finite (no NaN or Infinity)',
        path: path,
      );
    }
    return value;
  }

  static String _requireHexColor(Object? raw, String path) {
    final String value = _requireString(raw, path);
    if (!_hexColorRegex.hasMatch(value)) {
      throw TemplateValidationException(
        'INVALID_COLOR',
        'Color must match #RRGGBB (got "$value")',
        path: path,
      );
    }
    return value.toUpperCase();
  }

  static String _requireColorOrToken(Object? raw, String path) {
    final String value = _requireString(raw, path);
    if (allowedColorTokens.contains(value)) {
      return value;
    }
    if (_hexColorRegex.hasMatch(value)) {
      return value.toUpperCase();
    }
    throw TemplateValidationException(
      'INVALID_COLOR_OR_TOKEN',
      'Expected #RRGGBB or allowlisted color token (got "$value")',
      path: path,
    );
  }
}
