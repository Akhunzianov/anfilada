import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts, JSObject options);
}
@JS('URL.createObjectURL')
external JSString _createUrl(_Blob blob);
@JS('URL.revokeObjectURL')
external void _revokeUrl(JSString url);
@JS('document.createElement')
external _Anchor _createElement(JSString name);
@JS('document.body.appendChild')
external void _appendAnchor(_Anchor anchor);
extension type _Anchor._(JSObject _) implements JSObject {
  external set href(JSString value);
  external set download(JSString value);
  external void click();
  external void remove();
}
const studioDownloadSupported = true;
void downloadStudioPng(Uint8List bytes, String name) {
  final blob =
      _Blob([bytes.toJS].toJS, {'type': 'image/png'}.jsify() as JSObject);
  final url = _createUrl(blob);
  final anchor = _createElement('a'.toJS)
    ..href = url
    ..download = name.toJS;
  _appendAnchor(anchor);
  anchor.click();
  anchor.remove();
  Timer(const Duration(seconds: 5), () => _revokeUrl(url));
}
