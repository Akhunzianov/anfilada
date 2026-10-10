import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('document.createElement')
external _Input _createInput(JSString tag);
@JS('document.body.appendChild')
external void _appendInput(_Input input);

extension type _Input._(JSObject _) implements JSObject {
  external set type(JSString value);
  external set accept(JSString value);
  external set hidden(JSBoolean value);
  external set capture(JSString value);
  external set onchange(JSFunction value);
  external set oncancel(JSFunction value);
  external _Files? get files;
  external void click();
  external void remove();
}

extension type _Files._(JSObject _) implements JSObject {
  external _File? item(int index);
}

extension type _File._(JSObject _) implements JSObject {
  external int get size;
  external JSPromise<JSArrayBuffer> arrayBuffer();
}

const photoPickerSupported = true;

Future<Uint8List?> pickQuestPhoto({required bool camera}) {
  final result = Completer<Uint8List?>();
  final input = _createInput('input'.toJS)
    ..type = 'file'.toJS
    ..accept = 'image/jpeg,image/png,image/webp'.toJS
    ..hidden = true.toJS;
  if (camera) input.capture = 'environment'.toJS;
  input.oncancel = (() {
    input.remove();
    result.complete(null);
  }).toJS;
  input.onchange = (() {
    Future<void>(() async {
      try {
        final file = input.files?.item(0);
        if (file == null) {
          result.complete(null);
          return;
        }
        if (file.size > 20 * 1024 * 1024) {
          throw const FormatException('Image too large');
        }
        final bytes = await file.arrayBuffer().toDart;
        result.complete(bytes.toDart.asUint8List());
      } catch (error, stack) {
        result.completeError(error, stack);
      } finally {
        input.remove();
      }
    });
  }).toJS;
  _appendInput(input);
  input.click();
  return result.future;
}
