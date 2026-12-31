import 'dart:js_interop';

@JS('window.open')
external void _windowOpen(JSString url, JSString target, JSString features);

/// Opens strictly pre-validated `https://` links in a new tab with
/// `noopener,noreferrer` to prevent reverse-tabnabbing.
Future<bool> openValidatedHttpsUrl(String url) async {
  if (!url.startsWith('https://')) {
    return false;
  }
  _windowOpen(url.toJS, '_blank'.toJS, 'noopener,noreferrer'.toJS);
  return true;
}
