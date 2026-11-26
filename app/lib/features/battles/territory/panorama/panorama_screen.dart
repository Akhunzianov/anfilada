import '../../../../design/game_symbols.dart';
import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/progress_sync.dart';
import '../../../../design/tokens.dart';
import '../../../../design/widgets.dart';
import '../../../../l10n/app_localizations.dart';

import '../territory_widgets.dart';
import 'panorama_providers.dart';
import 'panorama_surface.dart';

class PanoramaScreen extends ConsumerStatefulWidget {
  const PanoramaScreen({super.key});
  @override
  ConsumerState<PanoramaScreen> createState() => _PanoramaScreenState();
}

class _PanoramaScreenState extends ConsumerState<PanoramaScreen> {
  bool _exploring = false;
  int _scoutRoom = 0;
  int? _selected;
  int? _walkRoom;
  bool _moving = true;

  Future<void> saveProgress(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(AppL10n.of(context).territoryPanoramaSaveFailed)));
      }
    }
  }

  void enter(int index) {
    final catalogue = ref.read(panoramaCatalogueProvider);
    saveProgress(() => ref.read(recordProgressProvider)(
        'panorama', catalogue.rooms[index].number, 1));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final images = ref.watch(panoramaImagesProvider);
    return Scaffold(
        appBar: AppBar(title: Text(l10n.territoryPanoramaTitle)),
        body: images.when(
            loading: () => Center(child: Text(l10n.territoryPanoramaLoading)),
            error: (_, __) =>
                AppEmptyState(message: l10n.territoryPanoramaMissing),
            data: _body));
  }

  Widget _body(List<ui.Image> images) {
    final l10n = AppL10n.of(context);
    final catalogue = ref.watch(panoramaCatalogueProvider);
    final visited = ref.watch(progressScoresProvider('panorama'));
    final game = ref.watch(panoramaExpeditionProvider);
    final notifier = ref.read(panoramaExpeditionProvider.notifier);
    final plan = ref.watch(placeMapProvider(catalogue.place));
    final document = ref.watch(panoramaDocumentProvider);
    final copyright = (document['copyright']!
        as Map<String, Object?>)[ref.watch(localeProvider)]! as String;
    if (plan == null) {
      return AppEmptyState(message: l10n.territoryPanoramaMissing);
    }
    final target = _exploring ? _scoutRoom : _walkRoom ?? game?.target ?? 0;
    final room = catalogue.rooms[target];
    final location = (document['locations'] as List<Object?>)[target]
        as Map<String, Object?>;
    final links = location['links'] as List<Object?>? ?? [];
    final reveal = !_exploring && game != null && game.resolved;
    return ListView(
        key: ValueKey((_exploring, _scoutRoom, game?.index, game?.finished)),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (game == null && !_exploring) ...[
            GradientHeader(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const Icon(Icons.threesixty, color: AppColors.card),
                  const SizedBox(height: AppSpacing.md),
                  Text(l10n.territoryPanoramaTagline,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(color: AppColors.card)),
                  const SizedBox(height: AppSpacing.md),
                  Text(l10n.territoryPanoramaRules,
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(color: AppColors.card)),
                ])),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
                icon: const Icon(Icons.explore),
                label: Text(l10n.territoryPanoramaStart),
                onPressed: () {
                  setState(() => _walkRoom = null);
                  saveProgress(() => notifier.start(images.length));
                }),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
                icon: const Icon(Icons.travel_explore),
                label: Text(l10n.territoryPanoramaExplore),
                onPressed: () {
                  final locations = document['locations'] as List<Object?>;
                  final connected = locations.indexWhere((value) =>
                      ((value as Map<String, Object?>)['links']
                                  as List<Object?>? ??
                              [])
                          .isNotEmpty);
                  setState(() {
                    _scoutRoom = connected < 0 ? 0 : connected;
                    _exploring = true;
                  });
                  enter(_scoutRoom);
                }),
          ] else if (game != null && game.finished && !_exploring) ...[
            AppCard(
                child: Column(children: [
              const GameIcon(Icons.emoji_events_rounded),
              Text(l10n.territoryPanoramaCompleted,
                  style: Theme.of(context).textTheme.headlineSmall),
              Text('${game.correct} / ${game.deck.length}',
                  style: Theme.of(context).textTheme.headlineMedium),
              Text(l10n.territoryPanoramaNoRewards),
              FilledButton(
                  onPressed: () {
                    setState(() {
                      _selected = null;
                      _walkRoom = null;
                    });
                    saveProgress(() => notifier.start(images.length));
                  },
                  child: Text(l10n.territoryReplay)),
            ])),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.territoryReview,
                style: Theme.of(context).textTheme.titleLarge),
            for (var index = 0; index < game.history.length; index++)
              AppCard(
                  child: ListTile(
                leading: Icon(
                    game.history[index].correct
                        ? Icons.check_circle
                        : Icons.location_on,
                    color: game.history[index].correct
                        ? AppColors.success
                        : AppColors.palaceGold),
                title: Text(
                    '${index + 1}. ${catalogue.rooms[game.history[index].target].number} · ${catalogue.rooms[game.history[index].target].title}'),
                subtitle: Text(
                    '${l10n.territoryPanoramaYourPin}: ${catalogue.rooms[game.history[index].guess].number}'),
                trailing: const Icon(Icons.threesixty),
                onTap: () => setState(() {
                  _scoutRoom = game.history[index].target;
                  _exploring = true;
                }),
              )),
          ] else ...[
            if (_exploring) ...[
              Text(l10n.panoramaVisited(visited.length,
                  catalogue.rooms.map((r) => r.number).toSet().length)),
              Text(room.title,
                  style: Theme.of(context).textTheme.headlineSmall),
              Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (var index = 0; index < catalogue.rooms.length; index++)
                      if (index ==
                          catalogue.rooms.indexWhere(
                              (r) => r.number == catalogue.rooms[index].number))
                        ChoiceChip(
                            label: Text(
                                '${visited.containsKey(catalogue.rooms[index].number) ? '✓ ' : ''}${catalogue.rooms[index].number} · ${catalogue.rooms[index].title}'),
                            selected: catalogue.rooms[_scoutRoom].number ==
                                catalogue.rooms[index].number,
                            onSelected: (_) {
                              setState(() => _scoutRoom = index);
                              enter(index);
                            }),
                  ]),
              TextButton(
                  onPressed: () => setState(() => _exploring = false),
                  child: Text(game == null
                      ? l10n.territoryPanoramaBack
                      : l10n.territoryPanoramaReturn)),
            ] else ...[
              Text(
                  '${l10n.territoryRound} ${game!.index + 1} / ${game.deck.length}',
                  style: Theme.of(context).textTheme.titleLarge),
              Text(l10n.territoryPanoramaTakeTime),
              const SizedBox(height: AppSpacing.md),
            ],
            SwitchListTile(
                title: Text(l10n.territoryPanoramaMoving),
                subtitle: Text(l10n.territoryPanoramaMovingHint),
                value: _moving,
                onChanged: (value) => setState(() => _moving = value)),
            LayoutBuilder(builder: (context, constraints) {
              final yaw =
                  -(location['yaw_degrees']! as num).toDouble() * math.pi / 180;
              final exits = [
                for (final value in links)
                  if (value case final Map<String, Object?> link)
                    PanoramaExit(
                        link['target'] as int,
                        -(link['pan_degrees'] as num).toDouble() *
                            math.pi /
                            180,
                        (link['tilt_degrees'] as num).toDouble() *
                            math.pi /
                            180),
              ];
              final viewer = _PanoramaCard(
                  key: ValueKey('pano-$target'),
                  image: images[target],
                  initialYaw: yaw,
                  exits: _moving && !reveal ? exits : const [],
                  onMove: (value) {
                    setState(() {
                      if (_exploring) {
                        _scoutRoom = value;
                      } else {
                        _walkRoom = value;
                      }
                    });
                    enter(value);
                  });
              final map = TerritoryMap(
                  rooms: catalogue.rooms,
                  roomIndices: [
                    for (var i = 0; i < catalogue.rooms.length; i++)
                      if (i ==
                          catalogue.rooms.indexWhere(
                              (r) => r.number == catalogue.rooms[i].number))
                        i
                  ],
                  owners: {
                    if (_exploring)
                      for (var i = 0; i < catalogue.rooms.length; i++)
                        if (visited.containsKey(catalogue.rooms[i].number))
                          i: 0,
                  },
                  plan: plan,
                  selected: _exploring
                      ? catalogue.rooms
                          .indexWhere((r) => r.number == room.number)
                      : _selected,
                  revealed: reveal || _exploring
                      ? catalogue.rooms
                          .indexWhere((r) => r.number == room.number)
                      : null,
                  onSelect: reveal
                      ? null
                      : (value) {
                          if (_exploring) {
                            setState(() => _scoutRoom = value);
                            enter(value);
                          } else {
                            setState(() => _selected = value);
                          }
                        });
              return constraints.maxWidth >= 1000
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Expanded(child: viewer),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(child: map)
                        ])
                  : Column(children: [
                      viewer,
                      const SizedBox(height: AppSpacing.md),
                      map
                    ]);
            }),
            if (_moving && !reveal && links.isEmpty)
              Text(l10n.territoryPanoramaNoExit),
            const SizedBox(height: AppSpacing.md),
            if (!_exploring && !reveal)
              FilledButton.icon(
                  key: const ValueKey('panorama-confirm'),
                  icon: const Icon(Icons.location_on),
                  onPressed: _selected == null
                      ? null
                      : () {
                          setState(() => _walkRoom = null);
                          saveProgress(() => notifier.answer(_selected!));
                        },
                  label: Text(_selected == null
                      ? l10n.territoryChoose
                      : '${l10n.territoryConfirm} · ${catalogue.rooms[_selected!].number}')),
            if (reveal || _exploring) ...[
              AppCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    if (reveal)
                      Text(
                          game.history.last.correct
                              ? l10n.territoryPanoramaCorrect
                              : l10n.territoryPanoramaDifferent,
                          style: Theme.of(context).textTheme.titleLarge),
                    Text(
                        '${l10n.territoryReveal}: ${room.number} · ${room.title}'),
                    const SizedBox(height: AppSpacing.sm),
                    Text(room.explanation),
                    TerritoryPanoramaLink(room: room),
                  ])),
              if (!_exploring)
                FilledButton(
                    onPressed: () {
                      setState(() {
                        _selected = null;
                        _walkRoom = null;
                      });
                      saveProgress(notifier.next);
                    },
                    child: Text(game!.index == images.length - 1
                        ? l10n.territoryPanoramaResults
                        : l10n.territoryNext)),
            ],
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(copyright, style: Theme.of(context).textTheme.labelSmall),
        ]);
  }
}

class _PanoramaCard extends StatelessWidget {
  const _PanoramaCard(
      {required this.image,
      required this.initialYaw,
      this.exits = const [],
      this.onMove,
      super.key});
  final ui.Image image;
  final double initialYaw;
  final List<PanoramaExit> exits;
  final ValueChanged<int>? onMove;

  @override
  Widget build(BuildContext context) => AppCard(
          child: Column(children: [
        SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.55,
            child: PanoramaSurface(
                image: image,
                cubeAtlas: true,
                initialYaw: initialYaw,
                exits: exits,
                onMove: onMove)),
        OutlinedButton.icon(
            icon: const Icon(Icons.fullscreen),
            label: Text(AppL10n.of(context).territoryPanoramaFullscreen),
            onPressed: () => showDialog<void>(
                context: context,
                useSafeArea: true,
                builder: (context) => Dialog.fullscreen(
                        child: Scaffold(
                      appBar: AppBar(
                          title:
                              Text(AppL10n.of(context).territoryPanoramaTitle),
                          leading: IconButton(
                              tooltip:
                                  AppL10n.of(context).territoryPanoramaBack,
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.of(context).pop())),
                      body: PanoramaSurface(
                          image: image,
                          cubeAtlas: true,
                          initialYaw: initialYaw),
                    )))),
      ]));
}
