import '../../design/story_widgets.dart';
import '../../core/narration/narration_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import '../story/domain/story.dart';
import 'game_controller.dart';

Map<String, Object?>? caseData(WidgetRef ref, StoryAdventure story) =>
    (ref.watch(adventureCatalogueProvider).json['cases']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .where((item) => item['id'] == story.caseId)
        .firstOrNull;

/// Context comes from this run's checkpoint, never another visit's global journal.
class CaseConnection extends ConsumerWidget {
  const CaseConnection(
      {required this.story, required this.checkpoint, super.key});
  final StoryAdventure story;
  final StoryCheckpoint checkpoint;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = caseData(ref, story);
    if (data == null || checkpoint.step >= story.steps.length) {
      return const SizedBox();
    }
    if (story.steps[checkpoint.step].kind == StoryTaskKind.deduction &&
        checkpoint.solved) {
      return const SizedBox();
    }
    final catalogue = ref.watch(adventureCatalogueProvider),
        locale = ref.watch(localeProvider);
    final completed = story.steps
        .take(checkpoint.step + (checkpoint.solved ? 1 : 0))
        .where((step) =>
            step.taskId != null &&
            catalogue.task(step.taskId!)?['clue_id'] != null)
        .toList();
    if (completed.isEmpty) return const SizedBox();
    final id = catalogue.task(completed.last.taskId!)!['clue_id'];
    final text = catalogue.text(
        (data['connections'] as Map<String, Object?>?)?[id], locale);
    if (text.isEmpty) return const SizedBox();
    return Padding(
        key: ValueKey('case-connection-$id'),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PixelVasily(
              size: 64,
              motion: VasilyMotion.thinking,
              loop: false,
              skin: ref.watch(cachedVasilySkinProvider)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
              child:
                  Text(text, style: Theme.of(context).textTheme.titleMedium)),
        ]));
  }
}

class CaseFinale extends ConsumerStatefulWidget {
  const CaseFinale({required this.story, required this.checkpoint, super.key});
  final StoryAdventure story;
  final StoryCheckpoint checkpoint;
  @override
  ConsumerState<CaseFinale> createState() => _CaseFinaleState();
}

class _CaseFinaleState extends ConsumerState<CaseFinale>
    with SingleTickerProviderStateMixin {
  late final animation = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2800));
  bool started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      animation.value = 1;
      started = true;
    } else if (!started) {
      started = true;
      animation.forward();
    }
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story, checkpoint = widget.checkpoint;
    final deduction =
        story.steps.indexWhere((step) => step.kind == StoryTaskKind.deduction);
    // A direct route or an unfinished deduction must never reveal the solution.
    if (deduction < 0 || checkpoint.step <= deduction) return const SizedBox();
    final data = caseData(ref, story);
    if (data == null) return const SizedBox();
    final catalogue = ref.watch(adventureCatalogueProvider),
        locale = ref.watch(localeProvider),
        l10n = AppL10n.of(context);
    final clues =
        (data['clues']! as List<Object?>).cast<Map<String, Object?>>();
    final picture = ref
        .watch(bundledContentProvider)
        .quest(data['reveal_picture_quest_id']! as String, locale)
        ?.picture;
    return AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final visible = (animation.value * (clues.length + 1)).floor();
          return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: StoryLayout.readingWidth),
                  child: Column(
                      key: const ValueKey('case-finale'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                            child: PixelVasily(
                                size: 144,
                                motion: VasilyMotion.celebration,
                                loop: false,
                                skin: ref.watch(cachedVasilySkinProvider))),
                        Text(l10n.caseRevealTitle,
                            style: Theme.of(context).textTheme.headlineSmall),
                        for (final (index, clue) in clues.indexed)
                          if (index < visible)
                            Padding(
                                key: ValueKey('case-reveal-${clue['id']}'),
                                padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.sm),
                                child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                          index == 1 || index == 3
                                              ? Icons.link
                                              : Icons.check,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                          child: Text(catalogue.text(
                                              clue['text'], locale))),
                                    ])),
                        if (visible > clues.length) ...[
                          if (picture != null)
                            Align(
                                alignment: Alignment.center,
                                child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                        maxWidth: StoryLayout.detailWidth),
                                    child: AspectRatio(
                                        aspectRatio: (catalogue.discoveries
                                                        .where((entry) =>
                                                            entry[
                                                                'picture_quest_id'] ==
                                                            data[
                                                                'reveal_picture_quest_id'])
                                                        .firstOrNull?[
                                                    'image_ratio'] as num? ??
                                                1)
                                            .toDouble(),
                                        child: PictureBanner(
                                            picture: picture,
                                            showCaption: true)))),
                          Text(catalogue.text(data['reveal_caption'], locale),
                              style: Theme.of(context).textTheme.titleLarge),
                          if (picture != null)
                            Text('${picture.author} · ${picture.license}',
                                style: Theme.of(context).textTheme.bodySmall),
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                    child: Text(catalogue.text(
                                        data['ending_text'], locale))),
                                NarrationButton(
                                    text: catalogue.text(
                                        data['ending_text'], locale))
                              ]),
                          Text(catalogue.text(data['fiction_notice'], locale),
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                        Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                                key: const ValueKey('case-reveal-control'),
                                onPressed: () {
                                  if (MediaQuery.disableAnimationsOf(context)) {
                                    animation.value = 1;
                                  } else if (animation.isCompleted) {
                                    animation.forward(from: 0);
                                  } else {
                                    animation.value = 1;
                                  }
                                },
                                child: Text(animation.isCompleted
                                    ? l10n.caseRevealReplay
                                    : l10n.caseRevealSkip))),
                      ])));
        });
  }
}
