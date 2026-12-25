import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/features/battles/battle_providers.dart';
import 'package:anfilada/features/battles/battle_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

class _LiveStub extends LiveBattleNotifier {
  _LiveStub(this.readView);
  final LiveBattleView Function() readView;

  @override
  LiveBattleView build(String code) => readView();
}

void main() {
  testWidgets('disconnect disables answers and retry reconnects the battle',
      (tester) async {
    const round = BattleRound(
        index: 0,
        isYear: false,
        prompt: 'Choose a detail',
        options: ['Flowers', 'Sword'],
        resolved: false,
        answeredBy: {},
        answers: []);
    const battle = BattleState(
        code: 'ABC234',
        mode: BattleMode.live,
        status: BattleStatus.active,
        courseSlug: 'demo.course',
        rounds: [round],
        players: [
          BattlePlayer(
              userId: 'me',
              displayName: 'Guest 001',
              score: 0,
              finished: false),
          BattlePlayer(
              userId: 'rival',
              displayName: 'Guest 002',
              score: 0,
              finished: false)
        ],
        me: 'me');
    var connections = 0;
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      battleProvider('ABC234').overrideWith((ref) => Stream.value(battle)),
      liveBattleProvider.overrideWith(() => _LiveStub(() {
            connections++;
            return LiveBattleView(
                phase: LivePhase.round,
                state: battle,
                round: round,
                lostConnection: connections == 1);
          })),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: BattleScreen(code: 'ABC234'))));
    await tester.pumpAndSettle();
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Guest 001'), findsNothing);
    expect(find.text('Guest 002'), findsOneWidget);
    FilledButton answerButton() => tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Flowers'));
    await tester.ensureVisible(find.text('Flowers'));
    expect(answerButton().onPressed, isNull);
    final warning = find.textContaining('The round timer keeps running');
    expect(warning, findsOneWidget);
    await tester.ensureVisible(find.text('Try again'));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(connections, 2);
    expect(warning, findsNothing);
    expect(find.text('Try again'), findsNothing);
    await tester.ensureVisible(find.text('Flowers'));
    expect(answerButton().onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
