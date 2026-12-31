import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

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
  return StoredExport(
    filePath: 'memory://$fileName',
    fileName: fileName,
    mimeType: mimeType,
    memoryBytes: bytes,
  );
}

Future<void> shareStoredExport(StoredExport export, {required String subject}) async {
  final Uint8List? data = export.memoryBytes;
  if (data == null) {
    return;
  }
  await Share.shareXFiles(
    <XFile>[XFile.fromData(data, mimeType: export.mimeType, name: export.fileName)],
    subject: subject,
  );
}

Future<void> cleanupStoredExports() async {
  // Web preview keeps exports in memory only; nothing on disk to clean up.
}
