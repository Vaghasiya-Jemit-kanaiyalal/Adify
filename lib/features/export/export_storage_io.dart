import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const String _exportsSubdir = 'exports';
const MethodChannel _downloadsChannel =
    MethodChannel('com.postermint.app/downloads');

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
}) async {
  // Always save a scoped temp copy so the Share button works via FileProvider.
  final Directory baseCache = await getTemporaryDirectory();
  final Directory exportDir = Directory(p.join(baseCache.path, _exportsSubdir));
  if (!exportDir.existsSync()) {
    await exportDir.create(recursive: true);
  }
  final String filePath = p.join(exportDir.path, fileName);
  final File file = File(filePath);
  await file.writeAsBytes(bytes, flush: true);

  bool savedToDownloads = false;
  String? downloadLocation;
  if (Platform.isAndroid) {
    try {
      final String? saved = await _downloadsChannel.invokeMethod<String>(
        'saveToDownloads',
        <String, Object>{
          'bytes': bytes,
          'fileName': fileName,
          'mimeType': mimeType,
        },
      );
      if (saved != null && saved.isNotEmpty) {
        savedToDownloads = true;
        downloadLocation = saved;
      }
    } on MissingPluginException {
      // Headless unit test or older embedder without the native channel.
    } on PlatformException {
      // Fall back gracefully to scoped temp file + Share action.
    }
  }

  return StoredExport(
    filePath: filePath,
    fileName: fileName,
    mimeType: mimeType,
    savedToDownloads: savedToDownloads,
    downloadLocation: downloadLocation,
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
