import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:anfilada/core/narration/narration_button.dart';
import 'package:anfilada/core/narration/voice.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class LocalVoice implements NarrationVoice {
  bool available = true;
  String? spoken, language;
  int stops = 0;
  void Function()? done;
  @override
  bool speak(String text, String language, void Function() onDone) {
    stop();
    if (!available) return false;
    spoken = text;
    this.language = language;
    done = onDone;
    return true;
  }

  @override
  void stop() {
    stops++;
    final callback = done;
    done = null;
    callback?.call();
  }
}

void main() {
  testWidgets(
      'narration is opt-in, stops on replacement/background and explains missing voices',
      (tester) async {
    final voice = LocalVoice();
    await tester.pumpWidget(ProviderScope(
        overrides: [
          narrationVoiceProvider.overrideWithValue(voice),
          localeProvider.overrideWith((ref) => 'en')
        ],
        child: const MaterialApp(
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            locale: Locale('en'),
            home: Scaffold(
                body: Column(children: [
              NarrationButton(text: 'First clue'),
              NarrationButton(text: 'Another clue')
            ])))));
    expect(voice.spoken, isNull);
    await tester.tap(find.byTooltip('Read aloud').first);
    await tester.pump();
    expect(voice.spoken, 'First clue');
    expect(voice.language, 'en');
    expect(find.byTooltip('Stop reading'), findsOneWidget);
    await tester.tap(find.byTooltip('Read aloud'));
    await tester.pump();
    expect(voice.spoken, 'Another clue');
    expect(find.byTooltip('Stop reading'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byTooltip('Stop reading'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    voice.available = false;
    await tester.tap(find.byTooltip('Read aloud').first);
    await tester.pump();
    expect(find.textContaining('No offline voice'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
