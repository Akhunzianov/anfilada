import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models.dart';
import '../../../core/providers.dart';
import '../battle_providers.dart';
import 'territory_catalogue.dart';
import 'territory_game.dart';

final territoryCatalogueProvider = Provider((ref) => TerritoryCatalogue(
    ref.watch(bundledContentProvider).territoryDocument,
    ref.watch(localeProvider)));

final territoryClockProvider = Provider<int Function()>((ref) {
  final clock = Stopwatch()..start();
  ref.onDispose(clock.stop);
  return () => clock.elapsedMilliseconds;
});

final createTerritoryProvider =
    Provider<Future<String> Function()>((ref) => () async {
          await ref.read(ensurePlayerProvider)();
          final match = await ref.read(apiClientProvider).createBattle(
              ref.read(territoryCatalogueProvider).courseSlug, BattleMode.live,
              variant: 'territory');
          ref.invalidate(myBattlesProvider);
          return match.code;
        });

class TerritoryPracticeView {
  const TerritoryPracticeView(
      {this.game, this.remainingMilliseconds = territoryRoundMilliseconds});
  final TerritoryGame? game;
  final int remainingMilliseconds;
}

class TerritoryPracticeNotifier
    extends AutoDisposeNotifier<TerritoryPracticeView> {
  Timer? _timer;
  int _startedMilliseconds = 0;
  int get _elapsed => ref.read(territoryClockProvider)() - _startedMilliseconds;
  @override
  TerritoryPracticeView build() {
    ref.onDispose(() {
      _timer?.cancel();
    });
    return const TerritoryPracticeView();
  }

  void start() {
    state = TerritoryPracticeView(
        game: TerritoryGame.start(
            roomCount: ref.read(territoryCatalogueProvider).rooms.length,
            random: Random()));
    _startClock();
  }

  void _startClock() {
    _timer?.cancel();
    _startedMilliseconds = ref.read(territoryClockProvider)();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final remaining = (territoryRoundMilliseconds - _elapsed)
          .clamp(0, territoryRoundMilliseconds);
      if (remaining == 0) {
        answer(null);
      } else {
        state = TerritoryPracticeView(
            game: state.game, remainingMilliseconds: remaining);
      }
    });
  }

  void answer(int? guess) {
    final game = state.game;
    if (game == null || game.resolved) return;
    _timer?.cancel();
    state = TerritoryPracticeView(
        game: game.resolve(guess: guess, elapsedMilliseconds: _elapsed),
        remainingMilliseconds: state.remainingMilliseconds);
  }

  void next() {
    final game = state.game;
    if (game == null || !game.resolved || game.finished) return;
    state = TerritoryPracticeView(game: game.next());
    _startClock();
  }
}

final territoryPracticeProvider = NotifierProvider.autoDispose<
    TerritoryPracticeNotifier,
    TerritoryPracticeView>(TerritoryPracticeNotifier.new);
