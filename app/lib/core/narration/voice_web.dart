import 'dart:js_interop';
import 'voice.dart';

@JS('globalThis.speechSynthesis')
external _Synthesis? get _synthesis;
extension type _Synthesis._(JSObject _) implements JSObject {
  external JSArray<_Voice> getVoices();
  external void speak(_Utterance utterance);
  external void cancel();
}
extension type _Voice._(JSObject _) implements JSObject {
  external JSString get lang;
  external JSBoolean get localService;
}
@JS('SpeechSynthesisUtterance')
extension type _Utterance._(JSObject _) implements JSObject {
  external factory _Utterance(JSString text);
  external set lang(JSString language);
  external set voice(_Voice voice);
  external set onend(JSFunction? callback);
  external set onerror(JSFunction? callback);
}
NarrationVoice createNarrationVoice() => _LocalBrowserVoice();

class _LocalBrowserVoice implements NarrationVoice {
  _Utterance? active;
  void Function()? done;
  @override
  bool speak(String text, String language, void Function() onDone) {
    stop();
    try {
      final engine = _synthesis;
      if (engine == null) return false;
      // Empty voice lists are normal before the browser finishes initialisation.
      // A later user tap retries. Never silently fall back to a remote voice.
      final voice = engine
          .getVoices()
          .toDart
          .where((voice) =>
              voice.localService.toDart &&
              voice.lang.toDart.toLowerCase().split(RegExp('[-_]')).first ==
                  language.split(RegExp('[-_]')).first)
          .firstOrNull;
      if (voice == null) return false;
      final utterance = _Utterance(text.toJS)
        ..lang = voice.lang
        ..voice = voice;
      active = utterance;
      done = onDone;
      void finished(JSAny? _) {
        if (!identical(active, utterance)) return;
        active = null;
        final callback = done;
        done = null;
        callback?.call();
      }

      utterance.onend = finished.toJS;
      utterance.onerror = finished.toJS;
      engine.speak(utterance);
      return true;
    } catch (_) {
      stop();
      return false;
    }
  }

  @override
  void stop() {
    active?.onend = null;
    active?.onerror = null;
    active = null;
    try {
      _synthesis?.cancel();
    } catch (_) {/* Unsupported embedded browser. */}
    final callback = done;
    done = null;
    callback?.call();
  }
}
