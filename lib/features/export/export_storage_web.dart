import 'dart:js_interop';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

@JS('Blob')
extension type _JSBlob._(JSObject _) implements JSObject {
  external factory _JSBlob(JSArray<JSAny> parts, _BlobPropertyBag options);
}

extension type _BlobPropertyBag._(JSObject _) implements JSObject {
  external factory _BlobPropertyBag({JSString type});
}

@JS('URL.createObjectURL')
external JSString _createObjectUrl(_JSBlob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(JSString url);

@JS('document.createElement')
external _JSAnchorElement _createAnchorElement(JSString tag);

extension type _JSAnchorElement._(JSObject _) implements JSObject {
  external set href(JSString value);
  external set download(JSString value);
  external void click();
}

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

bool _triggerBrowserDownload({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) {
  try {
    final _JSBlob blob = _JSBlob(
      <JSAny>[bytes.toJS].toJS,
      _BlobPropertyBag(type: mimeType.toJS),
    );
    final JSString url = _createObjectUrl(blob);
    final _JSAnchorElement anchor = _createAnchorElement('a'.toJS)
      ..href = url
      ..download = fileName.toJS;
    anchor.click();
    _revokeObjectUrl(url);
    return true;
  } catch (_) {
    return false;
  }
}

Future<StoredExport> saveExportPayload({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) async {
  final bool downloaded = _triggerBrowserDownload(
    bytes: bytes,
    fileName: fileName,
    mimeType: mimeType,
  );
  return StoredExport(
    filePath: 'memory://$fileName',
    fileName: fileName,
    mimeType: mimeType,
    memoryBytes: bytes,
    savedToDownloads: downloaded,
    downloadLocation: downloaded ? 'Downloads/$fileName' : null,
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
