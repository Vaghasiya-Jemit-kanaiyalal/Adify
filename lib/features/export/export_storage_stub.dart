import 'dart:typed_data';

class StoredExport {
  const StoredExport({
    required this.filePath,
    required this.fileName,
    required this.mimeType,
    this.memoryBytes,
    this.savedToDownloads = false,
    this.downloadLocation,
  });

  final String filePath;
  final String fileName;
  final String mimeType;
  final Uint8List? memoryBytes;
  final bool savedToDownloads;
  final String? downloadLocation;
}

Future<StoredExport> saveExportPayload({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) =>
    throw UnsupportedError('No export storage implementation for this platform');

Future<void> shareStoredExport(StoredExport export, {required String subject}) =>
    throw UnsupportedError('No export share implementation for this platform');

Future<void> cleanupStoredExports() =>
    throw UnsupportedError('No export cleanup implementation for this platform');
