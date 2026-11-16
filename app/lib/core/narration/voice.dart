/// Platform implementations never choose a remote synthesis service.
abstract interface class NarrationVoice {
  bool speak(String text, String language, void Function() onDone);
  void stop();
}
