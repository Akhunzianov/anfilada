import 'voice.dart';

NarrationVoice createNarrationVoice() => _UnavailableVoice();

class _UnavailableVoice implements NarrationVoice {
  @override
  bool speak(String text, String language, void Function() onDone) => false;
  @override
  void stop() {}
}
