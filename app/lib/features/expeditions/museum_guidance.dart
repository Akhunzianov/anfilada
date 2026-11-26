import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../story/domain/story.dart';
import '../story/application/story_progress.dart';
import 'expedition_plan.dart';
import 'game_controller.dart';

class MuseumRoomPlan extends ConsumerWidget {
  const MuseumRoomPlan({required this.destination, super.key});
  final String destination;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final map =
        ref.watch(placeMapProvider(ref.watch(selectedStoryMuseumProvider)));
    if (map == null || map.imageAsset == null) return const SizedBox();
    final current = ref.watch(currentMuseumRoomProvider);
    final l10n = AppL10n.of(context), colors = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(map.title, style: Theme.of(context).textTheme.titleMedium),
      InteractiveViewer(
          minScale: 1,
          maxScale: 6,
          child: AspectRatio(
              aspectRatio: map.width / map.height,
              child: LayoutBuilder(
                  builder: (context, box) => Stack(children: [
                        Positioned.fill(
                            child:
                                Image.asset(map.imageAsset!, fit: BoxFit.fill)),
                        for (final hall in map.halls.where((hall) =>
                            hall.number == destination ||
                            hall.number == current))
                          Positioned(
                              left: box.maxWidth * hall.x / map.width,
                              top: box.maxHeight * hall.y / map.height,
                              width: box.maxWidth * hall.w / map.width,
                              height: box.maxHeight * hall.h / map.height,
                              child: DecoratedBox(
                                  key: ValueKey('map-room-${hall.number}'),
                                  decoration: BoxDecoration(
                                      color: (hall.number == destination
                                              ? colors.tertiary
                                              : colors.primary)
                                          .withValues(alpha: .40),
                                      border: Border.all(
                                          color: hall.number == destination
                                              ? colors.tertiary
                                              : colors.primary,
                                          width: 3)))),
                      ])))),
      Text(
          '${l10n.visitDestination}: $destination${current.isEmpty ? '' : ' · ${l10n.visitReportedRoom}: $current'}'),
      if (map.attribution != null)
        Text(map.attribution!, style: Theme.of(context).textTheme.bodySmall),
      Text(l10n.visitMapNotice, style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}

Future<String?> chooseMuseumRoom(BuildContext context, WidgetRef ref,
    {required bool detour, required String destination}) {
  final catalogue = ref.read(adventureCatalogueProvider),
      locale = ref.read(localeProvider),
      l10n = AppL10n.of(context);
  final available = catalogue.tasks
      .where((task) =>
          task['mode'] == 'museum' &&
          task['case_id'] == null &&
          (!detour || task['room'] != destination))
      .map((task) => task['room']! as String)
      .toSet();
  return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                        detour
                            ? l10n.visitClosedTitle
                            : l10n.visitLocationTitle,
                        style: Theme.of(context).textTheme.headlineSmall),
                    Text(detour
                        ? l10n.visitDetourInfo
                        : l10n.visitChooseReported),
                    if (!detour)
                      TextButton(
                          onPressed: () => Navigator.pop(context, ''),
                          child: Text(l10n.visitUnknownRoom)),
                    for (final room in available)
                      Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: OutlinedButton(
                              key: ValueKey(
                                  '${detour ? 'detour' : 'report'}-room-$room'),
                              onPressed: () => Navigator.pop(context, room),
                              child: Text(
                                  '${l10n.storyRoom(room)} · ${catalogue.text((catalogue.rooms[room]! as Map<String, Object?>)['name'], locale)}'))),
                  ]))));
}

class MuseumGuidance extends ConsumerWidget {
  const MuseumGuidance(
      {required this.task,
      required this.checkpoint,
      required this.save,
      required this.arrived,
      super.key});
  final Map<String, Object?> task;
  final StoryCheckpoint checkpoint;
  final Future<bool> Function(StoryCheckpoint) save;
  final bool arrived;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final room = task['room']! as String;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      MuseumDestination(task: task, arrived: arrived),
      if (!arrived) Text(l10n.visitWalkNotice),
      ExpansionTile(
          key: ValueKey('room-plan-$room'),
          title: Text(l10n.expFloorPlan),
          children: [MuseumRoomPlan(destination: room)]),
      if (!arrived)
        FilledButton(
            key: const ValueKey('field-arrived'),
            onPressed: () async {
              if (await ref.read(reportMuseumRoomProvider)(room)) {
                await save(checkpoint.copyWith(puzzle: [
                  -1,
                  ...checkpoint.puzzle.where((value) => value >= 0)
                ]));
              }
            },
            child: Text(l10n.expArrived)),
      const SizedBox(height: AppSpacing.sm),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        TextButton(
            key: const ValueKey('report-other-room'),
            onPressed: () async {
              final chosen = await chooseMuseumRoom(context, ref,
                  detour: false, destination: room);
              if (chosen != null &&
                  await ref.read(reportMuseumRoomProvider)(chosen)) {
                await save(checkpoint.copyWith(
                    puzzle: checkpoint.puzzle
                        .where((value) => value >= 0)
                        .toList()));
              }
            },
            child: Text(l10n.visitElsewhere)),
        TextButton(
            key: const ValueKey('room-unavailable'),
            onPressed: () async {
              final chosen = await chooseMuseumRoom(context, ref,
                  detour: true, destination: room);
              if (chosen == null) return;
              if (await ref.read(selectMuseumDetourProvider)(chosen) &&
                  context.mounted) {
                context.go('/adventures/museum');
              }
            },
            child: Text(l10n.visitRoomClosed)),
      ]),
      if (ref.watch(museumDetourProvider) != null)
        TextButton(
            key: const ValueKey('resume-museum-visit'),
            onPressed: () async {
              if (await ref.read(selectMuseumDetourProvider)(null) &&
                  context.mounted) {
                context.go('/adventures/museum');
              }
            },
            child: Text(l10n.visitResume)),
      const SizedBox(height: AppSpacing.sm),
    ]);
  }
}

class MuseumDestination extends ConsumerWidget {
  const MuseumDestination(
      {required this.task, required this.arrived, super.key});
  final Map<String, Object?> task;
  final bool arrived;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(adventureCatalogueProvider),
        locale = ref.watch(localeProvider),
        l10n = AppL10n.of(context);
    final room = task['room']! as String;
    final arrival = task['arrival'] as Map<String, Object?>?;
    final colors = Theme.of(context).colorScheme;
    final instruction =
        catalogue.text(arrival?['find'] ?? task['wayfinding'], locale);
    return Material(
        key: ValueKey('museum-destination-$room'),
        color: colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
            side: BorderSide(color: colors.outline, width: 2)),
        child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(arrived ? l10n.visitAtDestination : l10n.visitFirstRoom,
                      style: Theme.of(context).textTheme.labelLarge),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(room,
                        style: Theme.of(context).textTheme.headlineLarge),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                        child: Text(
                            catalogue.text(
                                (catalogue.rooms[room]!
                                    as Map<String, Object?>)['name'],
                                locale),
                            style: Theme.of(context).textTheme.titleMedium)),
                  ]),
                  if (!arrived && arrival != null)
                    Text(catalogue.text(arrival['landmark'], locale)),
                  if (instruction.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(l10n.visitThenFind,
                        style: Theme.of(context).textTheme.labelLarge),
                    Text(instruction),
                  ],
                ])));
  }
}
