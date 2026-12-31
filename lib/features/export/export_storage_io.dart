import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const String _exportsSubdir = 'exports';

class StoredExport {
  const StoredExport({
    required this.filePath,
    required this.fileName,
    required this.mimeType,
    this.memoryBytes,
  });

  final String filePath;
  final String fileName;
  final String mimeType;
  final Uint8List? memoryBytes;
}

Future<StoredExport> saveExportPayload({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) async {
  final Directory baseCache = await getTemporaryDirectory();
  final Directory exportDir = Directory(p.join(baseCache.path, _exportsSubdir));
  if (!exportDir.existsSync()) {
    await exportDir.create(recursive: true);
  }
  final String filePath = p.join(exportDir.path, fileName);
  final File file = File(filePath);
  await file.writeAsBytes(bytes, flush: true);
  return StoredExport(
    filePath: filePath,
    fileName: fileName,
    mimeType: mimeType,
  );
}

Future<void> shareStoredExport(StoredExport export, {required String subject}) {
  return Share.shareXFiles(
    <XFile>[XFile(export.filePath, mimeType: export.mimeType, name: export.fileName)],
    subject: subject,
  );
}

Future<void> cleanupStoredExports() async {
  try {
    final Directory baseCache = await getTemporaryDirectory();
    final Directory exportDir = Directory(p.join(baseCache.path, _exportsSubdir));
    if (exportDir.existsSync()) {
      await exportDir.delete(recursive: true);
    }
  } catch (_) {
    // Best-effort cleanup on devices without temp directory access in tests.
  }
}
