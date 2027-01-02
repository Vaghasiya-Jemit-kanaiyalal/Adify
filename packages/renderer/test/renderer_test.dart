import 'dart:convert';
import 'dart:io';

import 'package:postermint_renderer/postermint_renderer.dart';
import 'package:test/test.dart';

class _FakeTextMeasurer implements TextMeasurer {
  @override
  TextLayoutMetrics measure({
    required String text,
    required String font,
    required double fontSize,
    required double maxWidth,
    required int maxLines,
  }) {
    final double approxCharWidth = fontSize * 0.55;
    final int charsPerLine = (maxWidth / approxCharWidth).floor().clamp(1, 10000);
    final int lineCount = (text.length / charsPerLine).ceil().clamp(1, 1000);
    final double width =
        lineCount == 1 ? text.length * approxCharWidth : maxWidth;
    final double height = lineCount * fontSize * 1.25;
    return TextLayoutMetrics(
      lineCount: lineCount,
      width: width,
      height: height,
    );
  }
}

Map<String, Object?> _baseValidTemplate() => <String, Object?>{
      'schemaVersion': 1,
      'size': <String, Object?>{'w': 89, 'h': 51, 'unit': 'mm', 'bleed': 3},
      'colors': <String, Object?>{
        'primary': '#B91C1C',
        'accent': '#FACC15',
        'text': '#FFFFFF',
      },
      'layers': <Object?>[
        <String, Object?>{
          'type': 'image',
          'bind': 'photo',
          'box': <double>[0.58, 0, 0.42, 1],
          'fit': 'cover',
        },
        <String, Object?>{
          'type': 'text',
          'bind': 'business.name',
          'box': <double>[0.06, 0.3, 0.48, 0.2],
          'color': r'$primaryText',
          'font': 'Baloo',
          'maxLines': 2,
          'autoFit': true,
        },
      ],
    };

void main() {
  group('300 DPI geometry & starter templates', () {
    test('visiting card 89x51 mm + 3 mm bleed equals 1122x673 px at 300 DPI', () {
      final TemplateSchema schema = TemplateValidator.parseJson(
        jsonEncode(_baseValidTemplate()),
      );
      expect(schema.size.toPixelSize(dpi: 300), const PixelSize(width: 1122, height: 673));
    });

    test('all 27 bundled fast-food templates pass strict validation', () {
      final Directory dir = Directory('../../assets/templates');
      final List<File> files = dir
          .listSync()
          .whereType<File>()
          .where((File f) => f.path.endsWith('.json'))
          .toList()
        ..sort((File a, File b) => a.path.compareTo(b.path));

      expect(files.length, 27);
      for (final File file in files) {
        final TemplateSchema schema = TemplateValidator.parseJson(
          file.readAsStringSync(),
        );
        expect(schema.schemaVersion, 1);
        expect(schema.layers, isNotEmpty);
      }
    });
  });

  group('WCAG contrast resolver', () {
    test('picks readable black/white achieving >= 4.5:1 across sample palette', () {
      const List<String> samples = <String>[
        '#000000',
        '#FFFFFF',
        '#B91C1C',
        '#FACC15',
        '#4338CA',
        '#0F766E',
        '#F97316',
        '#777777',
      ];
      for (final String hex in samples) {
        final String picked = ContrastResolver.pickReadableTextHex(hex);
        final double ratio = ContrastResolver.contrastRatio(
          ContrastResolver.parseHexColor(hex),
          ContrastResolver.parseHexColor(picked),
        );
        expect(ratio, greaterThanOrEqualTo(4.5), reason: 'Failed for $hex');
      }
    });
  });

  group('SceneBuilder EN/HI/GU & autoFit bounds', () {
    test('mm templates preserve exact proportional font size across 120 DPI preview and 300 DPI export', () {
      final TemplateSchema schema = TemplateValidator.parseJson(
        jsonEncode(_baseValidTemplate()),
      );
      final _FakeTextMeasurer measurer = _FakeTextMeasurer();
      final TemplateBindings bindings = const TemplateBindings(
        texts: <String, String>{'business.name': 'Spice Bite'},
      );
      final RenderScene preview = SceneBuilder.build(
        schema: schema,
        bindings: bindings,
        measurer: measurer,
        dpi: 120,
      );
      final RenderScene export = SceneBuilder.build(
        schema: schema,
        bindings: bindings,
        measurer: measurer,
        dpi: 300,
      );
      final DrawTextCommand pText =
          preview.commands.whereType<DrawTextCommand>().single;
      final DrawTextCommand eText =
          export.commands.whereType<DrawTextCommand>().single;
      final double previewRatio = pText.fontSize / preview.pixelSize.width;
      final double exportRatio = eText.fontSize / export.pixelSize.width;
      expect((previewRatio - exportRatio).abs(), lessThan(0.002));
    });

    test('renders long English, Hindi, and Gujarati names with bounded iterations', () {
      final TemplateSchema schema = TemplateValidator.parseJson(
        jsonEncode(_baseValidTemplate()),
      );
      final _FakeTextMeasurer measurer = _FakeTextMeasurer();
      const List<String> names = <String>[
        'Shree Mahakal Crispy Burger & Fast Food Express Junction',
        'श्री महाकाल क्रिस्पी बर्गर एंड फास्ट फूड जंक्शन',
        'શ્રી મહાકાલ ક્રિસ્પી બર્ગર અને ફાસ્ટ ફૂડ જંક્શન',
      ];

      for (final String name in names) {
        final RenderScene scene = SceneBuilder.build(
          schema: schema,
          bindings: TemplateBindings(
            texts: <String, String>{'business.name': name},
            imageAssetIds: const <String, String>{'photo': 'user_asset_001'},
          ),
          measurer: measurer,
        );
        expect(scene.commands.length, 2);
        final DrawTextCommand textCmd = scene.commands.last as DrawTextCommand;
        expect(textCmd.text, name);
        expect(textCmd.colorHex, anyOf('#000000', '#FFFFFF'));
      }
    });

    test('preserves ZWJ/ZWNJ while stripping control and bidi spoofing chars', () {
      const String dirty = 'બર્ગર\u0000\u202E\u200C\u200Dફૂડ\x07';
      final String clean = TemplateValidator.sanitizeText(dirty);
      expect(clean, 'બર્ગર\u200C\u200Dફૂડ');
    });

    test('autoFit never exceeds maxAutoFitIterations', () {
      final FittedTextResult result = LayoutEngine.fitText(
        text: 'A' * 500,
        font: 'NotoSans',
        bounds: const PixelRect(x: 0, y: 0, width: 120, height: 40),
        maxLines: 2,
        autoFit: true,
        minFontSize: 10,
        maxFontSize: 96,
        measurer: _FakeTextMeasurer(),
      );
      expect(result.iterations, lessThanOrEqualTo(LayoutEngine.maxAutoFitIterations));
      expect(result.fontSize, greaterThanOrEqualTo(10));
    });
  });

  group('Security & fuzz rejections (S-13, S-17)', () {
    test('rejects NaN / Infinity box values', () {
      final Map<String, Object?> bad = _baseValidTemplate();
      (bad['layers'] as List<Object?>).add(<String, Object?>{
        'type': 'rect',
        'box': <double>[double.nan, 0, 0.5, 0.5],
        'fill': '#000000',
      });
      expect(
        () => TemplateValidator.validateMap(bad),
        throwsA(isA<TemplateValidationException>()),
      );
    });

    test('rejects > 64 layers', () {
      final Map<String, Object?> bad = _baseValidTemplate();
      bad['layers'] = List<Object?>.generate(
        65,
        (_) => <String, Object?>{
          'type': 'rect',
          'box': <double>[0, 0, 0.1, 0.1],
          'fill': '#000000',
        },
      );
      expect(
        () => TemplateValidator.validateMap(bad),
        throwsA(isA<TemplateValidationException>()),
      );
    });

    test('rejects payload over 64 KB UTF-8', () {
      final String huge = '{"padding":"${'a' * 66000}"}';
      expect(
        () => TemplateValidator.parseJson(huge),
        throwsA(isA<TemplateValidationException>()),
      );
    });

    test('rejects font path traversal', () {
      final Map<String, Object?> bad = _baseValidTemplate();
      final Map<String, Object?> textLayer =
          (bad['layers'] as List<Object?>)[1] as Map<String, Object?>;
      textLayer['font'] = '../../system/evil.ttf';
      expect(
        () => TemplateValidator.validateMap(bad),
        throwsA(isA<TemplateValidationException>()),
      );
    });

    test('rejects external URL in image asset binding', () {
      final TemplateSchema schema = TemplateValidator.parseJson(
        jsonEncode(_baseValidTemplate()),
      );
      expect(
        () => SceneBuilder.build(
          schema: schema,
          bindings: const TemplateBindings(
            imageAssetIds: <String, String>{
              'photo': 'https://attacker.example/track.png',
            },
          ),
          measurer: _FakeTextMeasurer(),
        ),
        throwsA(isA<TemplateValidationException>()),
      );
    });

    test('rejects excessive JSON nesting depth', () {
      String nested = '0';
      for (int i = 0; i < 12; i++) {
        nested = '{"a":$nested}';
      }
      expect(
        () => TemplateValidator.parseJson(nested),
        throwsA(isA<TemplateValidationException>()),
      );
    });

    test('rejects prototype-like forbidden key', () {
      expect(
        () => TemplateValidator.parseJson('{"__proto__":{},"schemaVersion":1}'),
        throwsA(isA<TemplateValidationException>()),
      );
    });

    test('sanitizes path traversal and reserved Windows names for export', () {
      final DateTime ts = DateTime.utc(2026, 12, 31, 11, 5, 0);
      final String evil = FilenameSanitizer.buildExportFilename(
        rawName: '../../evil/../../burger!!',
        extension: 'pdf',
        timestampUtc: ts,
      );
      expect(evil, 'PosterMint_evil_burger_20261231_110500.pdf');
      expect(evil.contains('/'), isFalse);
      expect(evil.contains(r'\'), isFalse);
      expect(evil.contains('..'), isFalse);

      final String reserved = FilenameSanitizer.buildExportFilename(
        rawName: 'CON',
        extension: 'png',
        timestampUtc: ts,
      );
      expect(reserved, 'PosterMint_design_20261231_110500.png');
    });

    test('validates photo shapes, rotation bounds, and rejects invalid shape/border', () {
      final Map<String, Object?> valid = _baseValidTemplate();
      final Map<String, Object?> img =
          (valid['layers'] as List<Object?>)[0] as Map<String, Object?>;
      img['shape'] = 'hexagon';
      img['borderColor'] = r'$accent';
      img['borderWidth'] = 0.05;
      final TemplateSchema parsed = TemplateValidator.validateMap(valid);
      expect((parsed.layers.first as ImageLayer).shape, ShapeKind.hexagon);

      final Map<String, Object?> badShape = _baseValidTemplate();
      ((badShape['layers'] as List<Object?>)[0] as Map<String, Object?>)['shape'] =
          'star_evil';
      expect(
        () => TemplateValidator.validateMap(badShape),
        throwsA(isA<TemplateValidationException>()),
      );

      final Map<String, Object?> badRot = _baseValidTemplate();
      (badRot['layers'] as List<Object?>).add(<String, Object?>{
        'type': 'rect',
        'box': <double>[0, 0, 0.5, 0.5],
        'fill': '#000000',
        'rotationDeg': 999,
      });
      expect(
        () => TemplateValidator.validateMap(badRot),
        throwsA(isA<TemplateValidationException>()),
      );

      final Map<String, Object?> badBorder = _baseValidTemplate();
      ((badBorder['layers'] as List<Object?>)[0] as Map<String, Object?>)['borderWidth'] =
          0.9;
      expect(
        () => TemplateValidator.validateMap(badBorder),
        throwsA(isA<TemplateValidationException>()),
      );
    });

    test('applies valid textColorOverride and rejects invalid hex', () {
      final TemplateSchema schema = TemplateValidator.parseJson(
        jsonEncode(_baseValidTemplate()),
      );
      final RenderScene scene = SceneBuilder.build(
        schema: schema,
        bindings: const TemplateBindings(
          texts: <String, String>{'business.name': 'Spice Bite'},
        ),
        measurer: _FakeTextMeasurer(),
        textColorOverride: '#facc15',
      );
      final DrawTextCommand txt = scene.commands.last as DrawTextCommand;
      expect(txt.colorHex, '#FACC15');

      expect(
        () => SceneBuilder.build(
          schema: schema,
          bindings: const TemplateBindings(),
          measurer: _FakeTextMeasurer(),
          textColorOverride: 'javascript:alert(1)',
        ),
        throwsArgumentError,
      );
    });

    test('clamps layerOffsets safely against huge or NaN drag deltas', () {
      final TemplateSchema schema = TemplateValidator.parseJson(
        jsonEncode(_baseValidTemplate()),
      );
      final RenderScene base = SceneBuilder.build(
        schema: schema,
        bindings: const TemplateBindings(
          texts: <String, String>{'business.name': 'Spice Bite'},
        ),
        measurer: _FakeTextMeasurer(),
      );
      final RenderScene clamped = SceneBuilder.build(
        schema: schema,
        bindings: const TemplateBindings(
          texts: <String, String>{'business.name': 'Spice Bite'},
        ),
        measurer: _FakeTextMeasurer(),
        layerOffsets: const <int, LayerOffset>{
          1: LayerOffset(dx: 999.0, dy: double.nan),
        },
      );
      final double baseX = base.commands.last.bounds.x;
      final double movedX = clamped.commands.last.bounds.x;
      expect(movedX, greaterThan(baseX));
      expect(movedX.isFinite, isTrue);
      expect(clamped.commands.last.bounds.y, base.commands.last.bounds.y);
    });

    test('supports Canva-style dw/dh resize deltas safely', () {
      final TemplateSchema schema = TemplateValidator.parseJson(
        jsonEncode(_baseValidTemplate()),
      );
      final RenderScene base = SceneBuilder.build(
        schema: schema,
        bindings: const TemplateBindings(
          texts: <String, String>{'business.name': 'Maa Fast Food'},
        ),
        measurer: _FakeTextMeasurer(),
      );
      final RenderScene resized = SceneBuilder.build(
        schema: schema,
        bindings: const TemplateBindings(
          texts: <String, String>{'business.name': 'Maa Fast Food'},
        ),
        measurer: _FakeTextMeasurer(),
        layerOffsets: const <int, LayerOffset>{
          1: LayerOffset(dx: 0, dy: 0, dw: 0.25, dh: 0.15),
        },
      );
      expect(
        resized.commands.last.bounds.width,
        greaterThan(base.commands.last.bounds.width),
      );
      expect(
        resized.commands.last.bounds.height,
        greaterThan(base.commands.last.bounds.height),
      );
    });

    test('applies independent layerTextColors per text layer and rejects invalid hex', () {
      final Map<String, Object?> raw = _baseValidTemplate();
      (raw['layers'] as List<Object?>).add(<String, Object?>{
        'type': 'text',
        'bind': 'business.tagline',
        'box': <double>[0.1, 0.5, 0.8, 0.2],
        'color': '#FFFFFF',
        'font': 'NotoSans',
        'maxLines': 1,
        'autoFit': true,
        'align': 'left',
        'minFontSize': 10,
        'maxFontSize': 24,
      });
      final TemplateSchema schema = TemplateValidator.parseJson(jsonEncode(raw));
      final RenderScene scene = SceneBuilder.build(
        schema: schema,
        bindings: const TemplateBindings(
          texts: <String, String>{
            'business.name': 'Amber Chai House',
            'business.tagline': 'Brew • Toast • Bites',
          },
        ),
        measurer: _FakeTextMeasurer(),
        textColorOverride: '#ffffff',
        layerTextColors: const <int, String>{1: '#facc15'},
      );
      final List<DrawTextCommand> textCmds =
          scene.commands.whereType<DrawTextCommand>().toList();
      expect(textCmds.length, 2);
      expect(textCmds[0].colorHex, '#FACC15');
      expect(textCmds[1].colorHex, '#FFFFFF');

      expect(
        () => SceneBuilder.build(
          schema: schema,
          bindings: const TemplateBindings(),
          measurer: _FakeTextMeasurer(),
          layerTextColors: const <int, String>{1: 'javascript:alert(1)'},
        ),
        throwsArgumentError,
      );
    });

    test('clamps PhotoTransform safely inside bounds against extreme or NaN values', () {
      const PhotoTransform wild = PhotoTransform(
        zoom: 999.0,
        offsetX: double.nan,
        offsetY: -99.0,
        rotationDeg: 180.0,
      );
      final PhotoTransform safe = wild.clamped();
      expect(safe.zoom, 3.5);
      expect(safe.offsetX, 0.0);
      expect(safe.offsetY, -0.8);
      expect(safe.rotationDeg, 45.0);
    });
  });
}
