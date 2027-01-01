import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const String _photosSubdir = 'saved_photos';
const int _maxPhotoBytes = 10 * 1024 * 1024; // 10 MB hard cap
final RegExp _safeSegmentRegex = RegExp(r'^[a-zA-Z0-9_.-]{1,100}$');

String _safeSegment(String raw) {
  final String trimmed = p.basename(raw.trim());
  if (!_safeSegmentRegex.hasMatch(trimmed) ||
      trimmed == '.' ||
      trimmed == '..' ||
      trimmed.contains('..')) {
    throw ArgumentError('Unsafe photo storage identifier');
  }
  return trimmed;
}

Future<Directory> _baseDir() async {
  final Directory support = await getApplicationSupportDirectory();
  return Directory(p.join(support.path, _photosSubdir));
}

Future<Directory> _designDir(String userId, String designId) async {
  final Directory root = await _baseDir();
  final Directory dir = Directory(
    p.join(root.path, _safeSegment(userId), _safeSegment(designId)),
  );
  final String rootNorm = p.normalize(root.absolute.path);
  final String dirNorm = p.normalize(dir.absolute.path);
  if (!dirNorm.startsWith(rootNorm + p.separator)) {
    throw StateError('Resolved photo directory escapes sandbox');
  }
  return dir;
}

Future<void> saveDesignPhoto({
  required String userId,
  required String designId,
  required String bind,
  required Uint8List bytes,
}) async {
  if (bytes.isEmpty || bytes.length > _maxPhotoBytes) {
    throw ArgumentError('Photo byte size out of allowed bounds');
  }
  final Directory dir = await _designDir(userId, designId);
  if (!dir.existsSync()) {
    await dir.create(recursive: true);
  }
  final File file = File(p.join(dir.path, '${_safeSegment(bind)}.bin'));
  await file.writeAsBytes(bytes, flush: true);
}

Future<Uint8List?> loadDesignPhoto({
  required String userId,
  required String designId,
  required String bind,
}) async {
  try {
    final Directory dir = await _designDir(userId, designId);
    final File file = File(p.join(dir.path, '${_safeSegment(bind)}.bin'));
    if (!file.existsSync()) {
      return null;
    }
    final int len = await file.length();
    if (len <= 0 || len > _maxPhotoBytes) {
      return null;
    }
    return await file.readAsBytes();
  } catch (_) {
    return null;
  }
}

Future<void> deleteDesignPhotos({
  required String userId,
  required String designId,
}) async {
  try {
    final Directory dir = await _designDir(userId, designId);
    if (dir.existsSync()) {
      await dir.delete(recursive: true);
    }
  } catch (_) {
    // Best-effort cleanup.
  }
}

Future<void> wipeAllSavedPhotos() async {
  try {
    final Directory root = await _baseDir();
    if (root.existsSync()) {
      await root.delete(recursive: true);
    }
  } catch (_) {
    // Best-effort cleanup on logout/wipe (`S-11`).
  }
}
