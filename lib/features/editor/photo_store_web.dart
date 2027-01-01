import 'dart:typed_data';

const int _maxPhotoBytes = 10 * 1024 * 1024;
final Map<String, Uint8List> _memPhotos = <String, Uint8List>{};

String _key(String userId, String designId, String bind) =>
    '$userId::$designId::$bind';

Future<void> saveDesignPhoto({
  required String userId,
  required String designId,
  required String bind,
  required Uint8List bytes,
}) async {
  if (bytes.isEmpty || bytes.length > _maxPhotoBytes) {
    return;
  }
  _memPhotos[_key(userId, designId, bind)] = Uint8List.fromList(bytes);
}

Future<Uint8List?> loadDesignPhoto({
  required String userId,
  required String designId,
  required String bind,
}) async {
  final Uint8List? found = _memPhotos[_key(userId, designId, bind)];
  return found == null ? null : Uint8List.fromList(found);
}

Future<void> deleteDesignPhotos({
  required String userId,
  required String designId,
}) async {
  final String prefix = '$userId::$designId::';
  _memPhotos.removeWhere((String k, _) => k.startsWith(prefix));
}

Future<void> wipeAllSavedPhotos() async {
  _memPhotos.clear();
}
