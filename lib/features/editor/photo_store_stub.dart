import 'dart:typed_data';

Future<void> saveDesignPhoto({
  required String userId,
  required String designId,
  required String bind,
  required Uint8List bytes,
}) async {}

Future<Uint8List?> loadDesignPhoto({
  required String userId,
  required String designId,
  required String bind,
}) async =>
    null;

Future<void> deleteDesignPhotos({
  required String userId,
  required String designId,
}) async {}

Future<void> wipeAllSavedPhotos() async {}
