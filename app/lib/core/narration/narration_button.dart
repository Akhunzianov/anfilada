import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers.dart';
import '../../l10n/app_localizations.dart';
import 'platform.dart';
import 'voice.dart';

final narrationVoiceProvider = Provider<NarrationVoice>((ref) {
  final voice = createNarrationVoice();
  ref.onDispose(voice.stop);
  return voice;
});

/// Tap-to-read only. Text remains visible; route/background changes stop speech.
class NarrationButton extends ConsumerStatefulWidget {
  const NarrationButton({required this.text, super.key});
  final String text;
  @override
  ConsumerState<NarrationButton> createState() => _NarrationButtonState();
}

class _NarrationButtonState extends ConsumerState<NarrationButton>
    with WidgetsBindingObserver {
  bool playing = false, closing = false;
  NarrationVoice? voice;
  String? language;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void stop() {
    if (playing) voice?.stop();
  }

  @override
  void dispose() {
    closing = true;
    stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(NarrationButton old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) stop();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider), l10n = AppL10n.of(context);
    if (language != null && language != locale) {
      // Provider changes occur during build: defer playback cancellation to avoid
      // setting state on another active button while widgets are being built.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) stop();
      });
    }
    language = locale;
    return IconButton(
      tooltip: playing ? l10n.narrationStop : l10n.narrationPlay,
      icon:
          Icon(playing ? Icons.stop_circle_outlined : Icons.volume_up_outlined),
      onPressed: () {
        if (playing) {
          stop();
          return;
        }
        voice = ref.read(narrationVoiceProvider);
        final started = voice!.speak(widget.text, locale, () {
          if (mounted && !closing) setState(() => playing = false);
        });
        if (started) {
          setState(() => playing = true);
        } else {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l10n.narrationUnavailable)));
        }
      },
    );
  }
}
