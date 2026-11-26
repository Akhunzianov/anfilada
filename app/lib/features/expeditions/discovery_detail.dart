import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../design/story_widgets.dart';
import '../../design/theme_switch.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../story/domain/story.dart';
import 'expedition_tasks.dart';
import 'expedition_solution.dart';
import 'game_controller.dart';
import 'notebook.dart';
import 'museum_guidance.dart';
import 'task_feedback.dart';
import 'vasily_fact.dart';
import 'friend_challenge.dart';

final discoveryPracticeTaskProvider =
    Provider.family<Map<String, Object?>?, String>((ref, id) {
  final catalogue = ref.watch(adventureCatalogueProvider);
  if (!ref.watch(notebookEntriesProvider).contains(id)) return null;
  final entry = catalogue.discoveries.firstWhere((entry) => entry['id'] == id);
  final candidates = (entry['unlocks']! as List<Object?>)
      .map((id) => catalogue.task(id! as String)!)
      .where((task) =>
          [
            'inspect',
            'evidence',
            'difference',
            'match',
            'observation',
            'field',
            'deduction'
          ].contains(task['kind']) &&
          (task['kind'] != 'field' || task['questions'] != null))
      .toList();
  // Prefer a solo home puzzle, then an observation quiz converted to solo practice.
  candidates.sort((a, b) =>
      (a['mode'] == 'home' ? 0 : 1).compareTo(b['mode'] == 'home' ? 0 : 1));
  final task = candidates.firstOrNull;
  if (task == null) return null;
  return {
    ...task,
    'mode': 'home',
    'kind': task['kind'] == 'field' ? 'observation' : task['kind']
  };
});

class DiscoveryDetailScreen extends ConsumerWidget {
  const DiscoveryDetailScreen({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context),
        catalogue = ref.watch(adventureCatalogueProvider),
        locale = ref.watch(localeProvider);
    final entry =
        catalogue.discoveries.where((entry) => entry['id'] == id).firstOrNull;
    final unlocked =
        entry != null && ref.watch(notebookEntriesProvider).contains(id);
    final picture = unlocked && entry['picture_quest_id'] != null
        ? ref
            .watch(bundledContentProvider)
            .quest(entry['picture_quest_id']! as String, locale)
            ?.picture
        : null;
    return Scaffold(
        appBar: AppBar(
            leading: BackButton(onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/notebook');
              }
            }),
            title: Text(unlocked
                ? catalogue.text(entry['title'], locale)
                : l10n.notebookLocked),
            actions: const [AppThemeSwitch()]),
        body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: StoryLayout.readingWidth),
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: !unlocked
                        ? Text(l10n.notebookFindInAdventure)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                                Text(
                                    catalogue.text(
                                        entry['description'], locale),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                                const SizedBox(height: AppSpacing.md),
                                if (picture != null) ...[
                                  Text(l10n.discoveryWholeArtwork,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall),
                                  Text(l10n.discoveryZoomHelp),
                                  InteractiveViewer(
                                      minScale: 1,
                                      maxScale: 5,
                                      child: AspectRatio(
                                          aspectRatio:
                                              (entry['image_ratio']! as num)
                                                  .toDouble(),
                                          child: LayoutBuilder(
                                              builder: (context, box) {
                                            final rect = (entry['rect']!
                                                    as List<Object?>)
                                                .cast<num>();
                                            return Stack(
                                                fit: StackFit.expand,
                                                children: [
                                                  Image.asset(picture.asset,
                                                      fit: BoxFit.fill),
                                                  Positioned(
                                                      left: rect[0] *
                                                          box.maxWidth,
                                                      top: rect[1] *
                                                          box.maxHeight,
                                                      width:
                                                          (rect[2] - rect[0]) *
                                                              box.maxWidth,
                                                      height:
                                                          (rect[3] - rect[1]) *
                                                              box.maxHeight,
                                                      child: IgnorePointer(
                                                          child: DecoratedBox(
                                                              key: const ValueKey(
                                                                  'discovery-context-highlight'),
                                                              decoration: BoxDecoration(
                                                                  border: Border.all(
                                                                      color: Theme.of(
                                                                              context)
                                                                          .colorScheme
                                                                          .tertiary,
                                                                      width:
                                                                          3)))))
                                                ]);
                                          }))),
                                  Text(picture.caption,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  Text('${picture.author} · ${picture.license}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                ] else ...[
                                  DiscoveryIllustration(
                                      entry: entry, height: 180),
                                  if (catalogue.task(
                                          (entry['unlocks']! as List<Object?>)
                                              .first! as String)?['room']
                                      case final String room)
                                    MuseumRoomPlan(destination: room),
                                ],
                                const SizedBox(height: AppSpacing.md),
                                Text(l10n.commonUnverifiedContent,
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                                if (ref.watch(
                                        discoveryPracticeTaskProvider(id)) !=
                                    null)
                                  FilledButton(
                                      key: const ValueKey('discovery-practice'),
                                      onPressed: () => context
                                          .push('/notebook/$id/practice'),
                                      child: Text(l10n.discoveryPractice)),
                                Text(l10n.discoveryPracticeNotice,
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ])))));
  }
}

class DiscoveryPracticeScreen extends ConsumerStatefulWidget {
  const DiscoveryPracticeScreen({required this.id, super.key});
  final String id;
  @override
  ConsumerState<DiscoveryPracticeScreen> createState() =>
      _DiscoveryPracticeState();
}

class _DiscoveryPracticeState extends ConsumerState<DiscoveryPracticeScreen> {
  StoryCheckpoint checkpoint = const StoryCheckpoint();
  int run = 0;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context),
        task = ref.watch(discoveryPracticeTaskProvider(widget.id));
    return Scaffold(
        appBar: AppBar(
            leading: BackButton(onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/notebook/${widget.id}');
              }
            }),
            title: Text(l10n.discoveryPractice),
            actions: const [AppThemeSwitch()]),
        body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: StoryLayout.readingWidth),
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l10n.discoveryPracticeNotice),
                          if (task == null)
                            Text(l10n.notebookFindInAdventure)
                          else if (checkpoint.solved) ...[
                            Text(l10n.discoveryPracticeDone,
                                style:
                                    Theme.of(context).textTheme.headlineSmall),
                            TaskDebrief(taskId: task['id']! as String),
                            VasilyFact(taskId: task['id']! as String),
                            CopyChallengeButton(taskId: task['id']! as String),
                            ExpeditionSolution(taskId: task['id']! as String),
                            FilledButton(
                                key: const ValueKey('practice-again'),
                                onPressed: () => setState(() {
                                      checkpoint = const StoryCheckpoint();
                                      run++;
                                    }),
                                child: Text(l10n.discoveryPracticeAgain)),
                          ] else
                            ExpeditionTask(
                              key: ValueKey('practice-${widget.id}-$run'),
                              taskId: task['id']! as String,
                              taskOverride: task,
                              checkpoint: checkpoint,
                              save: (value) async {
                                if (mounted) {
                                  setState(() => checkpoint = value);
                                }
                                return true;
                              },
                            ),
                        ])))));
  }
}
