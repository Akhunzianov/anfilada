import '../../expeditions/friend_challenge.dart';
import '../../expeditions/case_board.dart';
import '../../expeditions/case_choices.dart';
import '../../expeditions/epilogue.dart';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers.dart';
import '../../../design/story_widgets.dart';
import '../../../design/tokens.dart';
import '../../../design/vasily_dialogue.dart';
import '../../../l10n/app_localizations.dart';
import '../../pixel_trial/pixel_art.dart';
import '../application/story_progress.dart';
import '../domain/story.dart';
import '../../expeditions/expedition_plan.dart';
import '../../expeditions/planner_screen.dart';
import '../../expeditions/game_widgets.dart';
import '../../expeditions/game_controller.dart';
import '../../expeditions/casebook.dart';

class AdventureSelectionScreen extends ConsumerStatefulWidget {
  const AdventureSelectionScreen({required this.location, super.key});
  final StoryLocation location;
  @override
  ConsumerState<AdventureSelectionScreen> createState() => _AdventureMapState();
}

class _AdventureMapState extends ConsumerState<AdventureSelectionScreen> {
  bool busy = false;
  int restartCount = 0;
  final GlobalKey focusAnchor = GlobalKey(debugLabel: 'current-map-level');
  String? focusedCheckpoint;
  Future<void> restartHome() async {
    if (busy || widget.location != StoryLocation.home) return;
    final l10n = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text(l10n.homeRestart),
              content: Text(l10n.homeRestartInfo),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(l10n.storyStay)),
                FilledButton(
                    key: const ValueKey('home-restart-confirm'),
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(l10n.homeRestart)),
              ],
            ));
    if (!mounted || confirmed != true) return;
    final store = ref.read(storyProgressStoreProvider);
    final previous = ref.read(storyProgressProvider(StoryLocation.home));
    setState(() => busy = true);
    final saved = await ref
        .read(storyProgressProvider(StoryLocation.home).notifier)
        .write(const StoryCheckpoint());
    if (!mounted) return;
    setState(() {
      busy = false;
      if (saved) {
        restartCount++;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(saved ? l10n.homeRestartDone : l10n.storySaveError),
      action: !saved
          ? null
          : SnackBarAction(
              label: l10n.homeRestartUndo,
              onPressed: () async {
                if (!mounted || store != ref.read(storyProgressStoreProvider)) {
                  return;
                }
                final restored = await ref
                    .read(storyProgressProvider(StoryLocation.home).notifier)
                    .write(previous);
                if (!restored && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.storySaveError)));
                }
              }),
    ));
  }

  Future<void> open(StoryAdventure story, StoryLevel? level) async {
    if (busy) return;
    if (level?.status == StoryLevelStatus.locked) return;
    if (level?.status == StoryLevelStatus.done) {
      context.go('/solutions/${widget.location.name}/${level!.number}');
      return;
    }
    setState(() => busy = true);
    var saved = false;
    try {
      final checkpoint = ref.read(storyProgressProvider(widget.location));
      if (level?.number == 1 &&
          checkpoint.step == 0 &&
          !story.id.contains('.expedition.')) {
        if (story.caseId != null) {
          final lead = await showCaseLeadChoice(context,
              intro: story.steps.first.text,
              skin: ref.read(cachedVasilySkinProvider));
          if (!mounted || lead == null) return;
          if (!await ref.read(chooseCaseLeadProvider)(widget.location, lead)) {
            return;
          }
          await ref.read(storyDocumentProvider.future);
        } else {
          final l10n = AppL10n.of(context);
          final choice = await showVasilyDialogue(context,
              id: 'intro',
              title: l10n.pixelVasily,
              message: story.steps.first.text,
              primary: story.steps.first.action,
              secondary: l10n.pixelStayOnMap,
              skin: ref.read(cachedVasilySkinProvider));
          if (!mounted || choice != VasilyChoice.proceed) return;
        }
      }
      saved = await ref.read(selectStoryProvider)(widget.location);
      if (saved && level != null) {
        final controller =
            ref.read(storyProgressProvider(widget.location).notifier);
        final active =
            ref.read(storyAdventureProvider(widget.location)).valueOrNull ??
                story;
        saved = await controller.enterLevel(active, level.number);
      }
      if (!mounted) return;
      if (saved) {
        context.go('/story/${widget.location.name}?map=1');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppL10n.of(context).storySaveError)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    if (widget.location == StoryLocation.museum &&
        ref.watch(expeditionsEnabledProvider) &&
        ref.watch(adventureCatalogueProvider).tasks.isNotEmpty &&
        ref.watch(expeditionPlanProvider(
                ref.watch(selectedStoryMuseumProvider))) ==
            null &&
        ref.watch(museumCaseProvider) == null) {
      return const ExpeditionPlannerScreen();
    }
    final adventure = ref.watch(storyAdventureProvider(widget.location));
    final checkpoint = ref.watch(storyProgressProvider(widget.location));
    final locale = ref.watch(localeProvider);
    final museum = ref.watch(selectedStoryMuseumProvider);
    final docs = ref.watch(bundledContentProvider).storyDocuments;
    final story = adventure.valueOrNull;
    final levels = story?.levels(checkpoint) ?? [];
    final current =
        levels.where((l) => l.status == StoryLevelStatus.current).firstOrNull;
    final done = levels.where((l) => l.status == StoryLevelStatus.done).length;
    final focus = current ?? levels.lastOrNull;
    final focusStamp = '${story?.id}:${checkpoint.step}:${checkpoint.solved}';
    if (focusStamp != focusedCheckpoint) {
      focusedCheckpoint = focusStamp;
      if (focus != null && focus.number > 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = focusAnchor.currentContext;
          if (mounted && target != null) {
            Scrollable.ensureVisible(target,
                alignment: .4,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 300));
          }
        });
      }
    }
    return StoryFrame(
      scrollKey: ValueKey('map-restart-$restartCount'),
      leading: Text(l10n.storyYourAdventure,
          style: Theme.of(context).textTheme.titleLarge),
      trailing: IconButton(
          tooltip: l10n.storyChange,
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/rest')),
      bottom: SafeArea(
          child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
              child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: StoryPrimary(
                          key: const ValueKey('adventure-start'),
                          label: current == null
                              ? l10n.storyCabinet
                              : l10n.pixelOpenLevel(current.number),
                          onPressed: busy || story == null
                              ? null
                              : () => open(story, current)))))),
      child: adventure.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Text(l10n.storyMissing),
          data: (story) => Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.location == StoryLocation.home &&
                            (checkpoint.step > 0 || checkpoint.solved))
                          TextButton.icon(
                              key: const ValueKey('home-restart'),
                              onPressed: busy ? null : restartHome,
                              icon: const Icon(Icons.restart_alt),
                              label: Text(l10n.homeRestart)),
                        if (widget.location == StoryLocation.home)
                          Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: OutlinedButton.icon(
                                  key: const ValueKey('home-quick'),
                                  onPressed: () {
                                    final tasks = ref
                                        .read(adventureCatalogueProvider)
                                        .tasks
                                        .where(shareableTask)
                                        .toList();
                                    if (tasks.isEmpty) return;
                                    final task = tasks[
                                        DateTime.now().day % tasks.length];
                                    context
                                        .go('/quick/${task['challenge_code']}');
                                  },
                                  icon: const Icon(Icons.timer_outlined),
                                  label: Text(l10n.quickTitle))),
                        if (widget.location == StoryLocation.museum &&
                            ref.watch(museumDetourProvider) != null)
                          Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: OutlinedButton(
                                  key: const ValueKey('resume-museum-visit'),
                                  onPressed: () async {
                                    await ref
                                        .read(selectMuseumDetourProvider)(null);
                                  },
                                  child: Text(l10n.visitResume))),
                        if (widget.location == StoryLocation.museum &&
                            ref.watch(museumCaseProvider) != null &&
                            ref.watch(museumDetourProvider) == null)
                          Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: TextButton(
                                  key:
                                      const ValueKey('museum-change-adventure'),
                                  onPressed: () => context.go('/museum-plan'),
                                  child: Text(l10n.expReplan))),
                        if (widget.location == StoryLocation.home &&
                            ref.watch(visitMemoryProvider) != null)
                          Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: OutlinedButton(
                                  key: const ValueKey('home-epilogue'),
                                  onPressed: () =>
                                      ref.read(selectHomeEpilogueProvider)(
                                          ref.read(homeEpilogueProvider) == null
                                              ? ref.read(visitMemoryProvider)
                                              : null),
                                  child: Text(
                                      ref.watch(homeEpilogueProvider) == null
                                          ? l10n.epilogueOpen
                                          : l10n.expReturnPrevious))),
                        const AdventureGamePanel(compact: true),
                        if (story.caseId != null)
                          CaseBoard(
                              story: story,
                              checkpoint: checkpoint,
                              compact: true),
                        if (story.caseId != null)
                          CaseCluePanel(story: story, checkpoint: checkpoint),
                        if (ref.watch(expeditionsEnabledProvider) &&
                            ref
                                .watch(adventureCatalogueProvider)
                                .tasks
                                .isNotEmpty) ...[
                          ExpansionTile(
                              title: Text(l10n.expChallenges),
                              children: const [AdventureGamePanel()]),
                          if (widget.location == StoryLocation.home)
                            Padding(
                                padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm),
                                child: OutlinedButton(
                                  key: const ValueKey('home-daily'),
                                  onPressed: () async {
                                    final wasEpilogue =
                                        ref.read(homeEpilogueProvider) != null;
                                    await ref
                                        .read(selectHomeEpilogueProvider)(null);
                                    final wasBonus =
                                        ref.read(homeBonusRunProvider) ||
                                            ref.read(homeChangesRunProvider) ||
                                            wasEpilogue;
                                    if (!await ref.read(
                                        selectHomeChangesProvider)(false)) {
                                      return;
                                    }
                                    if (!await ref
                                        .read(selectHomeBonusProvider)(false)) {
                                      return;
                                    }
                                    await ref.read(selectHomeDailyProvider)(
                                        wasBonus ||
                                            ref
                                                .read(homeDailyRunProvider)
                                                .isEmpty);
                                  },
                                  child: Text(ref
                                              .watch(homeDailyRunProvider)
                                              .isEmpty ||
                                          ref.watch(homeBonusRunProvider) ||
                                          (ref.watch(homeChangesRunProvider) ||
                                              ref.watch(homeEpilogueProvider) !=
                                                  null)
                                      ? l10n.expPlayDaily
                                      : l10n.expMainAdventure),
                                )),
                          if (widget.location == StoryLocation.home)
                            Padding(
                                padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm),
                                child: FilledButton(
                                    key: const ValueKey('home-new-cases'),
                                    onPressed: () async {
                                      final current = ref
                                              .read(homeBonusRunProvider) &&
                                          !ref.read(homeChangesRunProvider) &&
                                          ref.read(homeEpilogueProvider) ==
                                              null;
                                      await ref.read(
                                          selectHomeEpilogueProvider)(null);
                                      if (!await ref.read(
                                          selectHomeChangesProvider)(false)) {
                                        return;
                                      }
                                      await ref.read(selectHomeBonusProvider)(
                                          !current);
                                    },
                                    child: Text(ref
                                                .watch(homeBonusRunProvider) &&
                                            !ref.watch(
                                                homeChangesRunProvider) &&
                                            ref.watch(homeEpilogueProvider) ==
                                                null
                                        ? l10n.expReturnPrevious
                                        : l10n.expNewCases))),
                        ],
                        if (widget.location == StoryLocation.home)
                          TextButton(
                              key: const ValueKey('home-changes'),
                              onPressed: () async {
                                final current =
                                    ref.read(homeChangesRunProvider) &&
                                        ref.read(homeEpilogueProvider) == null;
                                await ref
                                    .read(selectHomeEpilogueProvider)(null);
                                await ref
                                    .read(selectHomeChangesProvider)(!current);
                              },
                              child: Text(ref.watch(homeChangesRunProvider) &&
                                      ref.watch(homeEpilogueProvider) == null
                                  ? l10n.expReturnPrevious
                                  : l10n.changesTitle)),
                        const SizedBox(height: AppSpacing.md),
                        if (widget.location == StoryLocation.museum &&
                            story.id.contains('.expedition.')) ...[
                          StoryPaper(
                              child: Row(children: [
                            PixelVasily(
                                size: 80,
                                skin: ref.watch(cachedVasilySkinProvider)),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(story.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge),
                                  Text(story.museumName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                  TextButton(
                                      onPressed: () =>
                                          context.go('/museum-plan'),
                                      child: Text(l10n.expReplan)),
                                ])),
                          ])),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (ref.watch(storyMuseumIdsProvider).length > 1)
                          DropdownButtonFormField<String>(
                              key: ValueKey(museum),
                              initialValue: museum,
                              isExpanded: true,
                              decoration: InputDecoration(
                                  labelText: l10n.storyChooseMuseum),
                              items: [
                                for (final id
                                    in ref.watch(storyMuseumIdsProvider))
                                  DropdownMenuItem(
                                      value: id,
                                      child: Text((docs.firstWhere((d) =>
                                                  d['museum_id'] ==
                                                  id)['museum_name']!
                                              as Map<String, Object?>)[locale]!
                                          as String))
                              ],
                              onChanged: busy
                                  ? null
                                  : (id) async {
                                      if (id != null) {
                                        await ref.read(
                                            selectStoryMuseumProvider)(id);
                                      }
                                    }),
                        if (ref.watch(storyMuseumIdsProvider).length == 1 &&
                            !story.id.contains('.expedition.'))
                          Text(story.museumName,
                              style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: AppSpacing.md),
                        if (!story.id.contains('.expedition.'))
                          Row(children: [
                            Expanded(
                                child: Text(story.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium)),
                            IconButton(
                                tooltip: l10n.pixelAskVasily,
                                icon: const Icon(Icons.info_outline),
                                onPressed: () => showVasilyDialogue(context,
                                    id: 'help',
                                    title: l10n.pixelVasily,
                                    message: story.steps.first.text,
                                    primary: l10n.pixelBackToMap,
                                    skin: ref.read(cachedVasilySkinProvider))),
                          ]),
                        const SizedBox(height: AppSpacing.sm),
                        Row(children: [
                          Expanded(
                              child: Text(
                                  l10n.storyProgress(done, levels.length))),
                          Flexible(
                              child: Text(
                                  widget.location == StoryLocation.museum
                                      ? l10n.storyMuseum
                                      : l10n.storyHome,
                                  textAlign: TextAlign.right))
                        ]),
                        const SizedBox(height: AppSpacing.md),
                        LayoutBuilder(builder: (context, constraints) {
                          final spacing =
                              story.id.contains('.expedition.') ? 230.0 : 190.0;
                          final height = levels.length * spacing + 120;
                          final points = [
                            for (var i = 0; i < levels.length; i++)
                              Offset(
                                  constraints.maxWidth *
                                      (.5 + math.sin(i * 1.8) * .24),
                                  100.0 + i * spacing)
                          ];
                          return ClipRect(
                              child: SizedBox(
                                  height: height,
                                  child: Stack(children: [
                                    Positioned.fill(
                                        child: CustomPaint(
                                            painter: _PixelTrail(points, done,
                                                Theme.of(context).brightness))),
                                    for (final (i, level)
                                        in levels.indexed) ...[
                                      if (level.step.room case final room?
                                          when room.isNotEmpty &&
                                              (i == 0 ||
                                                  levels[i - 1].step.room !=
                                                      room))
                                        Positioned(
                                            top: points[i].dy - 90,
                                            left: 16,
                                            right: 16,
                                            child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 5),
                                                decoration: BoxDecoration(
                                                    color: PixelPalette.ink,
                                                    border: Border.all(
                                                        color:
                                                            PixelPalette.gold,
                                                        width: 2)),
                                                child: Text(
                                                    '${l10n.storyRoom(room)} · ${ref.read(adventureCatalogueProvider).text((ref.read(adventureCatalogueProvider).rooms[room] as Map<String, Object?>?)?['name'], locale)}',
                                                    textAlign: TextAlign.center,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .labelMedium
                                                        ?.copyWith(
                                                            color: PixelPalette.cream)))),
                                      Positioned(
                                          left: points[i].dx - 36,
                                          top: points[i].dy - 36,
                                          width: 72,
                                          height: 72,
                                          child: Semantics(
                                              key: level.number == focus?.number
                                                  ? focusAnchor
                                                  : null,
                                              button: true,
                                              excludeSemantics: true,
                                              enabled: !busy &&
                                                  level.status !=
                                                      StoryLevelStatus.locked,
                                              onTap: busy || level.status == StoryLevelStatus.locked
                                                  ? null
                                                  : () => open(story, level),
                                              label:
                                                  '${l10n.storyLevelNumber(level.number)}: ${level.step.title}',
                                              child: Tooltip(
                                                  message: level.status ==
                                                          StoryLevelStatus
                                                              .locked
                                                      ? l10n.storyLevelLocked
                                                      : level.status ==
                                                              StoryLevelStatus
                                                                  .done
                                                          ? l10n
                                                              .pixelReviewSolution
                                                          : l10n
                                                              .storyLevelCurrent,
                                                  child: FilledButton(
                                                      key: ValueKey(
                                                          'map-level-${level.number}-${level.status.name}'),
                                                      style: FilledButton.styleFrom(
                                                          padding:
                                                              EdgeInsets.zero,
                                                          disabledBackgroundColor:
                                                              const Color(
                                                                  0xFF667568),
                                                          disabledForegroundColor:
                                                              PixelPalette
                                                                  .cream,
                                                          backgroundColor:
                                                              level.status == StoryLevelStatus.done
                                                                  ? PixelPalette
                                                                      .green
                                                                  : PixelPalette
                                                                      .gold,
                                                          foregroundColor: level.status == StoryLevelStatus.done
                                                              ? Colors.white
                                                              : PixelPalette.ink,
                                                          shape: const RoundedRectangleBorder(),
                                                          side: const BorderSide(color: PixelPalette.ink, width: 3)),
                                                      onPressed: busy || level.status == StoryLevelStatus.locked ? null : () => open(story, level),
                                                      child: level.status == StoryLevelStatus.done
                                                          ? const Icon(Icons.check, size: 32)
                                                          : level.status == StoryLevelStatus.locked
                                                              ? const Icon(Icons.lock, size: 25)
                                                              : Text('${level.number}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)))))),
                                      Positioned(
                                          top: points[i].dy + 48,
                                          left: (points[i].dx - 100).clamp(
                                              8.0,
                                              math.max(8.0,
                                                  constraints.maxWidth - 208)),
                                          width: math.min(
                                              200, constraints.maxWidth - 16),
                                          child: Container(
                                              padding: const EdgeInsets.all(
                                                  AppSpacing.sm),
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .surfaceContainerLow,
                                              child: Text(
                                                  '${level.step.room == null || level.step.room!.isEmpty ? '' : '${level.step.room} · '}${level.step.title}',
                                                  textAlign: TextAlign.center,
                                                  maxLines: 3,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelLarge))),
                                    ],
                                  ])));
                        }),
                      ])))),
    );
  }
}

class _PixelTrail extends CustomPainter {
  _PixelTrail(this.points, this.done, this.brightness);
  final List<Offset> points;
  final int done;
  final Brightness brightness;
  @override
  void paint(Canvas canvas, Size size) {
    final dark = brightness == Brightness.dark;
    final paint = Paint()..isAntiAlias = false;
    canvas.drawRect(
        Offset.zero & size,
        paint
          ..color = dark ? const Color(0xFF244235) : const Color(0xFFDCE9CD));
    for (double y = 20; y < size.height; y += 64) {
      for (final x in [16.0, size.width - 44]) {
        canvas.drawRect(
            Rect.fromLTWH(x, y, 24, 24), paint..color = PixelPalette.green);
        canvas.drawRect(Rect.fromLTWH(x + 4, y - 4, 16, 8),
            paint..color = PixelPalette.gold.withValues(alpha: .7));
      }
    }
    for (var i = 0; i + 1 < points.length; i++) {
      final a = points[i], b = points[i + 1];
      for (double t = 0; t <= 1; t += .025) {
        final x = (a.dx + (b.dx - a.dx) * t) ~/ 8 * 8.0;
        final y = (a.dy + (b.dy - a.dy) * t) ~/ 8 * 8.0;
        canvas.drawRect(
            Rect.fromLTWH(x - 8, y - 8, 24, 24),
            paint
              ..color = i < done ? PixelPalette.gold : const Color(0xFF92A38A));
        canvas.drawRect(
            Rect.fromLTWH(x - 4, y - 4, 12, 12),
            paint
              ..color =
                  i < done ? PixelPalette.light : const Color(0xFFB9C4A5));
      }
    }
    for (var i = 0; i < points.length; i++) {
      final x = points[i].dx < size.width / 2 ? size.width - 60 : 12.0;
      final y = points[i].dy - 24;
      canvas.drawRect(
          Rect.fromLTWH(x + 4, y + 4, 44, 52), paint..color = PixelPalette.ink);
      canvas.drawRect(
          Rect.fromLTWH(x, y, 44, 52), paint..color = PixelPalette.gold);
      canvas.drawRect(Rect.fromLTWH(x + 4, y + 4, 36, 44),
          paint..color = PixelPalette.cream);
      canvas.drawRect(Rect.fromLTWH(x + 8, y + 8, 28, 36),
          paint..color = const Color(0xFF7FA99B));
      canvas.drawRect(Rect.fromLTWH(x + 24, y + 12, 8, 8),
          paint..color = PixelPalette.light);
      canvas.drawRect(Rect.fromLTWH(x + 8, y + 32, 28, 12),
          paint..color = PixelPalette.green);
      canvas.drawRect(Rect.fromLTWH(x + 12, y + 24, 8, 12),
          paint..color = i.isEven ? PixelPalette.shadow : PixelPalette.ink);
    }
  }

  @override
  bool shouldRepaint(_PixelTrail old) =>
      old.done != done || old.brightness != brightness || old.points != points;
}
