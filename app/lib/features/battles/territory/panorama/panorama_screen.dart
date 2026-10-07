import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../design/tokens.dart';
import '../../../../design/widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../territory_providers.dart';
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
    final catalogue = ref.watch(territoryCatalogueProvider);
    final game = ref.watch(panoramaExpeditionProvider);
    final notifier = ref.read(panoramaExpeditionProvider.notifier);
    final plan = ref.watch(placeMapProvider(catalogue.place));
    final document = ref.watch(panoramaDocumentProvider);
    final copyright = (document['copyright']!
        as Map<String, Object?>)[ref.watch(localeProvider)]! as String;
    if (plan == null) {
      return AppEmptyState(message: l10n.territoryPanoramaMissing);
    }
    final target = _exploring ? _scoutRoom : game?.target ?? 0;
    final room = catalogue.rooms[target];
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
                onPressed: () => notifier.start(images.length)),
            OutlinedButton.icon(
                icon: const Icon(Icons.travel_explore),
                label: Text(l10n.territoryPanoramaExplore),
                onPressed: () => setState(() => _exploring = true)),
          ] else if (game != null && game.finished && !_exploring) ...[
            AppCard(
                child: Column(children: [
              const Icon(Icons.emoji_events, color: AppColors.palaceGold),
              Text(l10n.territoryPanoramaCompleted,
                  style: Theme.of(context).textTheme.headlineSmall),
              Text('${game.correct} / ${game.deck.length}',
                  style: Theme.of(context).textTheme.headlineMedium),
              Text(l10n.territoryPanoramaNoRewards),
              FilledButton(
                  onPressed: () {
                    setState(() => _selected = null);
                    notifier.start(images.length);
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
              Text(room.title,
                  style: Theme.of(context).textTheme.headlineSmall),
              Wrap(spacing: AppSpacing.sm, children: [
                for (var index = 0; index < catalogue.rooms.length; index++)
                  ChoiceChip(
                      label: Text(
                          '${catalogue.rooms[index].number} · ${catalogue.rooms[index].title}'),
                      selected: _scoutRoom == index,
                      onSelected: (_) => setState(() => _scoutRoom = index)),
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
            LayoutBuilder(builder: (context, constraints) {
              final location = (document['locations']!
                  as List<Object?>)[target]! as Map<String, Object?>;
              final yaw =
                  -(location['yaw_degrees']! as num).toDouble() * math.pi / 180;
              final viewer = _PanoramaCard(
                  key: ValueKey('pano-$target'),
                  image: images[target],
                  initialYaw: yaw);
              final map = TerritoryMap(
                  rooms: catalogue.rooms,
                  owners: const {},
                  plan: plan,
                  selected: _exploring ? target : _selected,
                  revealed: reveal || _exploring ? target : null,
                  onSelect: _exploring || reveal
                      ? null
                      : (value) => setState(() => _selected = value));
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
            const SizedBox(height: AppSpacing.md),
            if (!_exploring && !reveal)
              FilledButton.icon(
                  key: const ValueKey('panorama-confirm'),
                  icon: const Icon(Icons.location_on),
                  onPressed: _selected == null
                      ? null
                      : () => notifier.answer(_selected!),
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
                      setState(() => _selected = null);
                      notifier.next();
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
      {required this.image, required this.initialYaw, super.key});
  final ui.Image image;
  final double initialYaw;

  @override
  Widget build(BuildContext context) => AppCard(
          child: Column(children: [
        SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.55,
            child: PanoramaSurface(
                image: image, cubeAtlas: true, initialYaw: initialYaw)),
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
