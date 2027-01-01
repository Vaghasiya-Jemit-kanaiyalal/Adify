import 'package:flutter_test/flutter_test.dart';
import 'package:postermint/core/security/order_link_validator.dart';
import 'package:postermint/features/editor/custom_photo_box.dart';
import 'package:postermint/features/editor/custom_textbox.dart';
import 'package:postermint/features/editor/editor_state_codec.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

void main() {
  group('PersistedEditorState codec', () {
    test('round-trips full editor visual state cleanly', () {
      const PersistedEditorState original = PersistedEditorState(
        paletteIndex: 3,
        textColorOverride: '#FACC15',
        layerTextColors: <int, String>{1: '#FFFFFF', 4: '#38BDF8'},
        photoShapeOverride: ShapeKind.arch,
        photoBorderWidthOverride: 0.03,
        photoTransforms: <String, PhotoTransform>{
          'photo': PhotoTransform(
            zoom: 1.8,
            offsetX: 0.15,
            offsetY: -0.2,
            rotationDeg: 12.0,
          ),
        },
        photoBinds: <String>['photo', 'secondaryPhoto', 'ep_1'],
        layerOffsets: <int, LayerOffset>{
          2: LayerOffset(dx: 0.05, dy: -0.04, dw: 0.1, dh: 0.02),
        },
        customTextBoxes: <CustomTextBox>[
          CustomTextBox(
            id: 'tb_1',
            text: 'Flat 20% Off',
            x: 0.4,
            y: 0.6,
            fontSizeFrac: 0.08,
            colorHex: '#FFFFFF',
          ),
        ],
        customPhotoBoxes: <CustomPhotoBox>[
          CustomPhotoBox(
            id: 'ep_1',
            x: 0.72,
            y: 0.34,
            w: 0.25,
            h: 0.28,
            shape: ShapeKind.hexagon,
            borderWidthFrac: 0.03,
            borderColorHex: '#FACC15',
          ),
        ],
        showOrderButtons: true,
        linkStyle: OrderLinkStyle.button,
        linkShape: OrderLinkShape.oval,
        linkSize: OrderLinkSize.large,
        linkColorMode: OrderLinkColorMode.custom,
        linkCustomColorHex: '#10B981',
        swiggyUrl: 'https://www.swiggy.com/restaurants/demo',
        swiggyLabel: 'Order Fast',
        linkRects: <OrderLinkType, (double, double, double, double)>{
          OrderLinkType.swiggy: (0.1, 0.85, 0.5, 0.08),
        },
      );

      final PersistedEditorState decoded =
          PersistedEditorState.decodeJson(original.encodeJson());
      expect(decoded.paletteIndex, 3);
      expect(decoded.textColorOverride, '#FACC15');
      expect(decoded.layerTextColors[4], '#38BDF8');
      expect(decoded.photoShapeOverride, ShapeKind.arch);
      expect(decoded.photoBorderWidthOverride, 0.03);
      expect(decoded.photoTransforms['photo']?.zoom, 1.8);
      expect(decoded.photoTransforms['photo']?.rotationDeg, 12.0);
      expect(decoded.photoBinds, <String>['photo', 'secondaryPhoto', 'ep_1']);
      expect(decoded.layerOffsets[2]?.dx, 0.05);
      expect(decoded.customTextBoxes.single.text, 'Flat 20% Off');
      expect(decoded.customPhotoBoxes.single.id, 'ep_1');
      expect(decoded.customPhotoBoxes.single.shape, ShapeKind.hexagon);
      expect(decoded.customPhotoBoxes.single.borderColorHex, '#FACC15');
      expect(decoded.showOrderButtons, isTrue);
      expect(decoded.linkShape, OrderLinkShape.oval);
      expect(decoded.linkSize, OrderLinkSize.large);
      expect(decoded.linkCustomColorHex, '#10B981');
      expect(decoded.swiggyUrl, 'https://www.swiggy.com/restaurants/demo');
      expect(decoded.swiggyLabel, 'Order Fast');
      expect(decoded.linkRects[OrderLinkType.swiggy]?.$3, 0.5);
    });

    test('safely ignores invalid hex, unknown binds, and malformed JSON', () {
      expect(
        PersistedEditorState.decodeJson('{bad json').paletteIndex,
        0,
      );
      final PersistedEditorState decoded = PersistedEditorState.decodeJson(
        '{"p":999,"tc":"javascript:alert(1)","ltc":{"1":"nothex"},"pt":{"../evil":[99,99,99,99],"photo":[99,-9,9,180]},"lb":{"sh":"diamond"},"cp":[{"id":"../bad","sh":"checker"},{"id":"ep_2","sh":"checker","x":9,"y":-9,"w":9,"h":0,"bc":"nope"}]}',
      );
      expect(decoded.paletteIndex, 20);
      expect(decoded.textColorOverride, isNull);
      expect(decoded.layerTextColors, isEmpty);
      expect(decoded.photoTransforms.containsKey('../evil'), isFalse);
      expect(decoded.photoTransforms['photo']?.zoom, 3.5);
      expect(decoded.photoTransforms['photo']?.rotationDeg, 45.0);
      expect(decoded.linkShape, OrderLinkShape.pill);
      expect(decoded.customPhotoBoxes.length, 1);
      expect(decoded.customPhotoBoxes.single.id, 'ep_2');
      expect(decoded.customPhotoBoxes.single.shape, ShapeKind.circle);
      expect(decoded.customPhotoBoxes.single.x, 0.96);
      expect(decoded.customPhotoBoxes.single.borderColorHex, '#FFFFFF');
    });
  });
}
