import 'package:postermint_renderer/postermint_renderer.dart';

/// User-added extra photo frame placed freely on any card, poster, menu,
/// or story. Strictly bounded for 3 GB RAM phones (`maxBoxes = 8`).
///
/// Its [id] (`ep_1`, `ep_2`, …) doubles as the safe storage bind key for
/// `photoTokens`, `photoTransforms`, and `saved_photos/{uid}/{designId}/{id}.bin`.
class CustomPhotoBox {
  const CustomPhotoBox({
    required this.id,
    this.x = 0.5,
    this.y = 0.5,
    this.w = 0.30,
    this.h = 0.30,
    this.shape = ShapeKind.circle,
    this.borderWidthFrac = 0.025,
    this.borderColorHex = '#FFFFFF',
  });

  static const int maxBoxes = 8;
  static final RegExp safeIdRegex = RegExp(r'^ep_[0-9]{1,6}$');

  /// Shapes permitted for user-added photo frames.
  static const List<ShapeKind> allowedShapes = <ShapeKind>[
    ShapeKind.circle,
    ShapeKind.rounded,
    ShapeKind.rect,
    ShapeKind.diamond,
    ShapeKind.hexagon,
    ShapeKind.arch,
    ShapeKind.pill,
    ShapeKind.starburst,
  ];

  final String id;

  /// Normalized center position in `[0.04..0.96]`.
  final double x;
  final double y;

  /// Normalized frame size in `[0.08..0.95]`.
  final double w;
  final double h;

  /// Frame clip shape.
  final ShapeKind shape;

  /// Border width as fraction of the shorter frame side (`0.0..0.08`).
  final double borderWidthFrac;

  /// Strict `#RRGGBB` hex color.
  final String borderColorHex;

  static bool isValidId(String raw) => safeIdRegex.hasMatch(raw);

  CustomPhotoBox copyWith({
    double? x,
    double? y,
    double? w,
    double? h,
    ShapeKind? shape,
    double? borderWidthFrac,
    String? borderColorHex,
  }) {
    final double nx =
        (x ?? this.x).isFinite ? (x ?? this.x).clamp(0.04, 0.96) : 0.5;
    final double ny =
        (y ?? this.y).isFinite ? (y ?? this.y).clamp(0.04, 0.96) : 0.5;
    final double nw =
        (w ?? this.w).isFinite ? (w ?? this.w).clamp(0.08, 0.95) : 0.30;
    final double nh =
        (h ?? this.h).isFinite ? (h ?? this.h).clamp(0.08, 0.95) : 0.30;
    final ShapeKind nextShape = shape ?? this.shape;
    final ShapeKind safeShape =
        allowedShapes.contains(nextShape) ? nextShape : ShapeKind.circle;
    final double nb = (borderWidthFrac ?? this.borderWidthFrac).isFinite
        ? (borderWidthFrac ?? this.borderWidthFrac).clamp(0.0, 0.08)
        : 0.025;
    final String rawHex = (borderColorHex ?? this.borderColorHex).trim().toUpperCase();
    ContrastResolver.parseHexColor(rawHex);
    return CustomPhotoBox(
      id: id,
      x: nx,
      y: ny,
      w: nw,
      h: nh,
      shape: safeShape,
      borderWidthFrac: nb,
      borderColorHex: rawHex,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CustomPhotoBox &&
      other.id == id &&
      other.x == x &&
      other.y == y &&
      other.w == w &&
      other.h == h &&
      other.shape == shape &&
      other.borderWidthFrac == borderWidthFrac &&
      other.borderColorHex == borderColorHex;

  @override
  int get hashCode => Object.hash(
        id,
        x,
        y,
        w,
        h,
        shape,
        borderWidthFrac,
        borderColorHex,
      );
}
