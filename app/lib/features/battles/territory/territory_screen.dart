import '../../../design/game_symbols.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api_client.dart';
import '../../../core/models.dart';
import '../../../core/providers.dart';
import '../../../design/tokens.dart';
import '../../../design/theme_switch.dart';
import '../arena_art.dart';
import '../../../design/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../battle_providers.dart';
import '../battle_widgets.dart';
import '../rematch.dart';
import 'territory_catalogue.dart';
import 'territory_providers.dart';
import 'territory_widgets.dart';

class TerritoryEntry extends StatelessWidget {
  const TerritoryEntry({super.key});
  @override
  Widget build(BuildContext context) => ModeCard(
      icon: Icons.explore_outlined,
      accent: AppColors.lapis,
      title: AppL10n.of(context).territoryTitle,
      subtitle: AppL10n.of(context).territoryTagline,
      onTap: () => context.push('/battles/territory'));
}

class TerritoryScreen extends ConsumerStatefulWidget {
  const TerritoryScreen({super.key});
  @override
  ConsumerState<TerritoryScreen> createState() => _TerritoryScreenState();
}

class _TerritoryScreenState extends ConsumerState<TerritoryScreen> {
  bool _creating = false;
  Future<void> _create() async {
    setState(() => _creating = true);
    try {
      final code = await ref.read(createTerritoryProvider)();
      if (mounted) await context.push('/battle/$code');
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error.code == 'server_required'
                ? AppL10n.of(context).battleNeedsServer
                : AppL10n.of(context).authServerUnreachable)));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final catalogue = ref.watch(territoryCatalogueProvider);

    return Scaffold(
        appBar: AppBar(
            actions: const [AppThemeSwitch()],
            title: Text(l10n.territoryTitle)),
        body: ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
          GradientHeader(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(l10n.territoryTagline,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(color: AppColors.card)),
                const SizedBox(height: AppSpacing.md),
                Text(l10n.territoryRules,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: AppColors.card)),
              ])),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
              icon: const Icon(Icons.threesixty),
              label: Text(l10n.territoryPanoramaTitle),
              onPressed: () => context.push('/battles/territory/panorama')),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
              icon: const Icon(Icons.pets),
              label: Text(l10n.territoryTrain),
              onPressed: () => context.push('/battles/territory/practice')),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.territoryTrainingHint, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
              icon: const ArenaSprite(ArenaIcon.flag, size: 26),
              onPressed: _creating || kUseStubApi ? null : _create,
              label: Text(l10n.territoryOnline)),
          const SizedBox(height: AppSpacing.sm),
          Text(kUseStubApi ? l10n.arenaOffline : l10n.territoryOnlineHint,
              textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.xl),
          Text(l10n.territoryExplore,
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.territoryExploreHint),
          const SizedBox(height: AppSpacing.md),
          for (final room in catalogue.rooms)
            Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: ExpansionTile(
                    title: Text('${room.number} · ${room.title}'),
                    leading: const Icon(Icons.travel_explore),
                    children: [
                      TerritoryPhoto(asset: room.asset, room: room),
                      TerritoryPanoramaLink(room: room),
                      Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Text(room.explanation)),
                      SelectableText('${room.sourceUrl}\n${room.licenseUrl}'),
                    ])),
        ]));
  }
}

class TerritoryPracticeScreen extends ConsumerWidget {
  const TerritoryPracticeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final catalogue = ref.watch(territoryCatalogueProvider);
    final view = ref.watch(territoryPracticeProvider);
    final game = view.game;
    final plan = ref.watch(placeMapProvider(catalogue.place));
    return Scaffold(
        appBar: AppBar(
            actions: const [AppThemeSwitch()],
            title: Text(l10n.territoryTitle)),
        body: game == null
            ? Center(
                child: FilledButton.icon(
                    icon: const Icon(Icons.pets),
                    onPressed: () =>
                        ref.read(territoryPracticeProvider.notifier).start(),
                    label: Text(l10n.territoryTrain)))
            : plan == null
                ? AppEmptyState(message: l10n.authServerUnreachable)
                : ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                        if (game.finished) ...[
                          _TerritoryOutcome(
                              myScore: game.score(0),
                              rivalScore: game.score(1)),
                          const SizedBox(height: AppSpacing.md),
                        ] else ...[
                          Text(
                              '${l10n.territoryRound} ${game.index + 1} / ${game.deck.length}',
                              style: Theme.of(context).textTheme.titleLarge),
                          if (game.index >= 6) Text(l10n.territoryRetake),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        TerritoryScore(
                            myScore: game.score(0),
                            rivalScore: game.score(1),
                            rivalName: l10n.territoryVasily),
                        const SizedBox(height: AppSpacing.md),
                        if (!game.finished)
                          TerritoryPuzzle(
                              key: ValueKey(game.index),
                              rooms: catalogue.rooms,
                              plan: plan,
                              owners: game.owners,
                              asset: catalogue.rooms[game.target].asset,
                              photoRoom: catalogue.rooms[game.target],
                              remainingMilliseconds: view.remainingMilliseconds,
                              locked: game.resolved,
                              revealed: game.resolved ? game.target : null,
                              capture: game.resolved
                                  ? game.history.last.capture
                                  : null,
                              onAnswer: ref
                                  .read(territoryPracticeProvider.notifier)
                                  .answer),
                        if (game.resolved && !game.finished) ...[
                          const SizedBox(height: AppSpacing.md),
                          FilledButton(
                              onPressed: ref
                                  .read(territoryPracticeProvider.notifier)
                                  .next,
                              child: Text(l10n.territoryNext)),
                        ],
                        if (game.finished) ...[
                          TerritoryMap(
                              rooms: catalogue.rooms,
                              owners: game.owners,
                              plan: plan),
                          const SizedBox(height: AppSpacing.md),
                          Text(l10n.territoryTrainingHint),
                          const SizedBox(height: AppSpacing.md),
                          FilledButton(
                              onPressed: ref
                                  .read(territoryPracticeProvider.notifier)
                                  .start,
                              child: Text(l10n.territoryReplay)),
                          const SizedBox(height: AppSpacing.lg),
                          Text(l10n.territoryReview,
                              style: Theme.of(context).textTheme.titleLarge),
                          for (var i = 0; i < game.history.length; i++)
                            _RoomReview(
                                index: i,
                                room: catalogue.rooms[game.history[i].target],
                                guess: game.history[i].guess == null
                                    ? l10n.territoryTimeout
                                    : catalogue
                                        .rooms[game.history[i].guess!].title),
                        ],
                      ]));
  }
}

class TerritoryLiveBody extends ConsumerStatefulWidget {
  const TerritoryLiveBody({required this.initial, super.key});
  final BattleState initial;
  @override
  ConsumerState<TerritoryLiveBody> createState() => _TerritoryLiveBodyState();
}

class _TerritoryLiveBodyState extends ConsumerState<TerritoryLiveBody> {
  Timer? _ticker;
  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final code = widget.initial.code;
    final view = widget.initial.status == BattleStatus.finished
        ? null
        : ref.watch(liveBattleProvider(code));
    final battle = view?.state ?? widget.initial;
    final catalogue = ref.watch(territoryCatalogueProvider);
    final plan = ref.watch(placeMapProvider(catalogue.place));
    if (plan == null) return AppEmptyState(message: l10n.authServerUnreachable);
    final finished = battle.status == BattleStatus.finished ||
        view?.phase == LivePhase.finished;
    final ownerIds = finished
        ? battle.territoryOwners
        : view?.territoryOwners ?? battle.territoryOwners;
    final owners = <int, int>{
      for (var i = 0; i < catalogue.rooms.length; i++)
        if (ownerIds.containsKey(catalogue.rooms[i].number))
          i: ownerIds[catalogue.rooms[i].number] == battle.me ? 0 : 1
    };
    final myScore = owners.values.where((owner) => owner == 0).length;
    final rivalScore = owners.values.where((owner) => owner == 1).length;
    final round = view?.round;
    final result =
        view?.phase == LivePhase.roundResult ? view?.lastResult : null;
    final remaining =
        (view?.deadline?.difference(DateTime.now()).inMilliseconds ?? 0)
            .clamp(0, 15000);
    final picture = round?.pictureFile;
    final room = catalogue.rooms
        .where((room) => room.asset == 'assets/pictures/$picture')
        .firstOrNull;
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
      if (view?.lostConnection ?? false)
        AppCard(
            child: Column(children: [
          Text(l10n.territoryConnectionLost),
          FilledButton(
              onPressed: () => ref.invalidate(liveBattleProvider(code)),
              child: Text(l10n.commonRetry)),
        ])),
      if (battle.status == BattleStatus.cancelled ||
          view?.phase == LivePhase.cancelled)
        const BattleCancelledCard()
      else if (finished)
        _TerritoryOutcome(myScore: myScore, rivalScore: rivalScore)
      else if (battle.status == BattleStatus.waiting)
        BattleCodeCard(
            code: code, onCancel: () => confirmCancelBattle(context, ref, code))
      else if (view?.phase == LivePhase.countdown)
        Text('${l10n.territoryGetReady} · ${view?.countdown}',
            style: Theme.of(context).textTheme.headlineMedium)
      else if (round == null)
        Text(l10n.territoryConnecting),
      const SizedBox(height: AppSpacing.md),
      TerritoryScore(
          myScore: myScore,
          rivalScore: rivalScore,
          rivalName: battle.opponent?.displayName ?? l10n.territoryRival),
      const SizedBox(height: AppSpacing.md),
      if (finished) ...[
        RematchControls(key: ValueKey(code), battle: battle),
        const SizedBox(height: AppSpacing.md)
      ],
      if (!finished &&
          round != null &&
          picture != null &&
          (view?.phase == LivePhase.round ||
              view?.phase == LivePhase.roundResult)) ...[
        Text(
            '${l10n.territoryRound} ${round.index + 1} / ${battle.rounds.length}',
            style: Theme.of(context).textTheme.titleLarge),
        if (round.index >= 6) Text(l10n.territoryRetake),
        const SizedBox(height: AppSpacing.md),
        TerritoryPuzzle(
            key: ValueKey(round.index),
            rooms: catalogue.rooms,
            plan: plan,
            owners: owners,
            asset: 'assets/pictures/$picture',
            photoRoom: room,
            remainingMilliseconds: remaining,
            locked: view?.answered == true || view?.lostConnection == true,
            revealed: result?.answer,
            capture: result?.captureOwner == null
                ? null
                : result?.captureOwner == battle.me
                    ? 0
                    : 1,
            explanation: result?.explanation,
            onAnswer: ref.read(liveBattleProvider(code).notifier).answer),
      ] else
        TerritoryMap(rooms: catalogue.rooms, owners: owners, plan: plan),
      if (finished) ...[
        const SizedBox(height: AppSpacing.md),
        FilledButton(
            onPressed: () => context.go('/battles/territory'),
            child: Text(l10n.territoryBack)),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.territoryReview,
            style: Theme.of(context).textTheme.titleLarge),
        for (final round in battle.rounds)
          if (round.answer != null)
            _RoomReview(
                index: round.index,
                room: catalogue.rooms[round.answer!],
                guess: round.answers
                        .where((answer) => answer.userId == battle.me)
                        .map((answer) => catalogue.rooms[answer.value].title)
                        .firstOrNull ??
                    l10n.territoryTimeout),
      ],
    ]);
  }
}

class _TerritoryOutcome extends StatelessWidget {
  const _TerritoryOutcome({required this.myScore, required this.rivalScore});
  final int myScore, rivalScore;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return GradientHeader(
        child: Column(children: [
      const GameIcon(Icons.emoji_events_rounded, size: AppSpacing.xl),
      Text(
          myScore > rivalScore
              ? l10n.territoryWon
              : myScore == rivalScore
                  ? l10n.territoryDraw
                  : l10n.territoryDefeat,
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(color: AppColors.card)),
      const SizedBox(height: AppSpacing.sm),
      Text(l10n.territoryResults,
          style: Theme.of(context)
              .textTheme
              .bodyLarge
              ?.copyWith(color: AppColors.card)),
    ]));
  }
}

class _RoomReview extends StatelessWidget {
  const _RoomReview(
      {required this.index, required this.room, required this.guess});
  final int index;
  final TerritoryRoom room;
  final String guess;
  @override
  Widget build(BuildContext context) => ExpansionTile(
          title: Text('${index + 1}. ${room.number} · ${room.title}'),
          subtitle: Text('${AppL10n.of(context).territoryYou}: $guess'),
          children: [
            TerritoryPhoto(asset: room.asset, room: room),
            TerritoryPanoramaLink(room: room),
            Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(room.explanation)),
            SelectableText('${room.sourceUrl}\n${room.licenseUrl}')
          ]);
}
